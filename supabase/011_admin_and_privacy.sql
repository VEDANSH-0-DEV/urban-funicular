-- Run once in the Supabase SQL editor (after 010). After this, running the community happens inside the app.

-- 1) Private birthdays: only the owner can read their date of birth. Everyone else sees only an age.
create table member_private(id uuid primary key references profiles(id) on delete cascade, dob date, anniversary date);
alter table member_private enable row level security;
create policy mp_own on member_private for all using(id=auth.uid()) with check(id=auth.uid());
grant select, insert, update, delete on member_private to authenticated;
alter table profiles add column age int;
insert into member_private(id,dob,anniversary) select id,dob,anniversary from profiles where dob is not null or anniversary is not null on conflict do nothing;
update profiles set age = date_part('year', age(current_date, dob))::int where dob is not null;
alter table profiles drop column dob, drop column anniversary;
create function sync_age() returns trigger language plpgsql security definer set search_path=public as $$
begin
 update profiles set age = case when new.dob is null then null else date_part('year', age(current_date, new.dob))::int end where id=new.id;
 return new;
end $$;
create trigger t_sync_age after insert or update of dob on member_private for each row execute function sync_age();
create function refresh_ages() returns void language plpgsql security definer set search_path=public as $$
begin
 if not is_admin() then raise exception 'Admins only'; end if;
 update profiles p set age = date_part('year', age(current_date, m.dob))::int from member_private m where m.id=p.id and m.dob is not null;
end $$;

-- 2) Suspension, admin roles, removing people, stats
alter table profiles add column suspended boolean not null default false;
create function is_suspended() returns boolean language sql security definer stable set search_path=public as $$ select coalesce((select suspended from profiles where id=auth.uid()),false) $$;
create function set_admin(p_user uuid, p_on boolean) returns void language plpgsql security definer set search_path=public as $$
begin
 if not is_admin() then raise exception 'Admins only'; end if;
 if not p_on and not exists(select 1 from profiles where is_admin and id<>p_user) then raise exception 'There must always be at least one admin'; end if;
 update profiles set is_admin=p_on where id=p_user;
end $$;
create function set_suspended(p_user uuid, p_on boolean) returns void language plpgsql security definer set search_path=public as $$
begin
 if not is_mod() then raise exception 'Moderators only'; end if;
 if exists(select 1 from profiles where id=p_user and is_admin) then raise exception 'Admins cannot be suspended'; end if;
 update profiles set suspended=p_on where id=p_user;
end $$;
create function admin_delete_user(p_user uuid) returns void language plpgsql security definer set search_path=public,auth as $$
begin
 if not is_admin() then raise exception 'Admins only'; end if;
 if p_user=auth.uid() then raise exception 'Use Delete my account for yourself'; end if;
 delete from auth.users where id=p_user;
end $$;
create function admin_stats() returns json language plpgsql security definer set search_path=public as $$
begin
 if not is_mod() then raise exception 'Moderators only'; end if;
 return json_build_object(
  'members',(select count(*) from profiles), 'suspended',(select count(*) from profiles where suspended),
  'posts',(select count(*) from posts), 'reels',(select count(*) from reels),
  'stories',(select count(*) from stories where created_at > now() - interval '24 hours'),
  'comments',(select count(*) from comments)+(select count(*) from reel_comments),
  'events',(select count(*) from events where starts_at > now()), 'messages',(select count(*) from messages),
  'reports',(select count(*) from reports where not resolved));
end $$;
grant execute on function refresh_ages(), set_admin(uuid,boolean), set_suspended(uuid,boolean), admin_delete_user(uuid), admin_stats(), is_suspended() to authenticated;

-- Suspended people can read but not post, comment, chat or create.
drop policy po_add on posts;         create policy po_add on posts for insert with check(author=auth.uid() and is_member() and not is_suspended());
drop policy c_add on comments;       create policy c_add on comments for insert with check(author=auth.uid() and is_member() and not is_suspended());
drop policy rl_add on reels;         create policy rl_add on reels for insert with check(author=auth.uid() and is_member() and not is_suspended());
drop policy rc_add on reel_comments; create policy rc_add on reel_comments for insert with check(author=auth.uid() and is_member() and not is_suspended());
drop policy s_add on stories;        create policy s_add on stories for insert with check(author=auth.uid() and is_member() and not is_suspended());
drop policy e_add on events;         create policy e_add on events for insert with check(created_by=auth.uid() and is_member() and not is_suspended());
drop policy m_add on messages;       create policy m_add on messages for insert with check(sender=auth.uid() and is_member() and not is_suspended() and (recipient is null or not blocked_pair(sender, recipient)));

-- 3) Announcements shown on everyone's Home
create table announcements(id bigint generated always as identity primary key, body text not null check (length(body) between 1 and 500), created_by uuid default auth.uid() references profiles(id) on delete set null, active boolean not null default true, created_at timestamptz default now());
alter table announcements enable row level security;
create policy a_read on announcements for select using(is_member() and (active or is_admin()));
create policy a_all on announcements for all using(is_admin()) with check(is_admin());
grant select, insert, update, delete on announcements to authenticated;

-- 4) Community settings (open or close sign-ups from inside the app)
create table app_settings(key text primary key, value jsonb not null);
alter table app_settings enable row level security;
create policy ap_read on app_settings for select using(true);
create policy ap_all on app_settings for all using(is_admin()) with check(is_admin());
grant select, insert, update, delete on app_settings to authenticated;
insert into app_settings values ('signups_open','true');
drop policy p_ins on profiles;
create policy p_ins on profiles for insert with check(id=auth.uid() and coalesce((select (value)::boolean from app_settings where key='signups_open'),true));

-- 5) People can edit their own post text and reel captions
revoke update on posts from authenticated; grant update(body,pinned) on posts to authenticated;
create policy po_edit on posts for update using(author=auth.uid()) with check(author=auth.uid());
create function guard_post_update() returns trigger language plpgsql security definer set search_path=public as $$
begin
 if new.pinned is distinct from old.pinned and not is_mod() then raise exception 'Only moderators can pin posts'; end if;
 if new.body is distinct from old.body and old.author <> auth.uid() then raise exception 'Only the author can edit a post'; end if;
 return new;
end $$;
create trigger t_guard_post before update on posts for each row execute function guard_post_update();
revoke update on reels from authenticated; grant update(caption) on reels to authenticated;
create policy rl_edit on reels for update using(author=auth.uid()) with check(author=auth.uid());

-- Optional nightly refresh of ages (needs the pg_cron extension):
-- select cron.schedule('dhartiputra-ages','10 0 * * *','update profiles p set age = date_part(''year'', age(current_date, m.dob))::int from member_private m where m.id=p.id and m.dob is not null');
