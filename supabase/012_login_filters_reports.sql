create or replace function handle_new_user() returns trigger language plpgsql security definer set search_path=public as $$
declare v_name text;
begin
 if exists(select 1 from profiles) and not coalesce((select (value)::boolean from app_settings where key='signups_open'),true) then
  return new;
 end if;
 v_name := coalesce(nullif(trim(new.raw_user_meta_data->>'full_name'),''), nullif(trim(new.raw_user_meta_data->>'name'),''), nullif(split_part(coalesce(new.email,''),'@',1),''), 'Member');
 insert into profiles(id,name,photo,is_admin)
 values(new.id, v_name, nullif(new.raw_user_meta_data->>'avatar_url',''), not exists(select 1 from profiles))
 on conflict (id) do nothing;
 return new;
end $$;

create table member_reports(
 id bigint generated always as identity primary key,
 reporter uuid not null default auth.uid() references profiles(id) on delete cascade,
 reported uuid not null references profiles(id) on delete cascade,
 category text not null default 'Something else',
 reason text not null check (length(trim(reason)) between 10 and 500),
 resolved boolean not null default false,
 created_at timestamptz default now(),
 check (reporter<>reported)
);
create unique index member_reports_open_once on member_reports(reporter, reported) where not resolved;
alter table member_reports enable row level security;
create policy mr_add on member_reports for insert with check(reporter=auth.uid() and is_member() and not is_suspended());
create policy mr_read on member_reports for select using(is_mod());
create policy mr_upd on member_reports for update using(is_mod()) with check(is_mod());
grant select, insert on member_reports to authenticated;
grant update(resolved) on member_reports to authenticated;

create or replace function admin_stats() returns json language plpgsql security definer set search_path=public as $$
begin
 if not is_mod() then raise exception 'Moderators only'; end if;
 return json_build_object(
  'members',(select count(*) from profiles), 'suspended',(select count(*) from profiles where suspended),
  'posts',(select count(*) from posts), 'reels',(select count(*) from reels),
  'stories',(select count(*) from stories where created_at > now() - interval '24 hours'),
  'comments',(select count(*) from comments)+(select count(*) from reel_comments),
  'events',(select count(*) from events where starts_at > now()), 'messages',(select count(*) from messages),
  'reports',(select count(*) from reports where not resolved)+(select count(*) from member_reports where not resolved));
end $$;
