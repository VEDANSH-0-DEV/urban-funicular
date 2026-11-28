-- Run once in the Supabase SQL editor (after 003_social.sql).
create table reel_comments(id bigint generated always as identity primary key, reel_id bigint not null references reels on delete cascade, author uuid not null default auth.uid() references profiles(id) on delete cascade, body text not null check (length(body) between 1 and 1000), created_at timestamptz default now());
alter table reel_comments enable row level security;
create policy rc_read on reel_comments for select using(is_member());
create policy rc_add on reel_comments for insert with check(author=auth.uid() and is_member());
create policy rc_del on reel_comments for delete using(author=auth.uid() or is_admin());
alter publication supabase_realtime add table reel_comments;
create function notify_reel_comment() returns trigger language plpgsql security definer set search_path=public as $$
declare a uuid;
begin
 select author into a from reels where id=new.reel_id;
 if a is not null and a<>new.author then insert into notifications(user_id,actor,kind) values(a,new.author,'reel_comment'); end if;
 return new;
end $$;
create trigger t_reel_comment after insert on reel_comments for each row execute function notify_reel_comment();

-- Phone push tokens. Nobody can read them from the app; only the server uses them.
create table device_tokens(token text primary key, user_id uuid not null references profiles(id) on delete cascade, platform text, updated_at timestamptz default now());
alter table device_tokens enable row level security;
create function register_device(p_token text, p_platform text) returns void language plpgsql security definer set search_path=public as $$
begin
 if not is_member() then raise exception 'Members only'; end if;
 insert into device_tokens(token,user_id,platform) values(p_token,auth.uid(),p_platform)
 on conflict (token) do update set user_id=auth.uid(), platform=excluded.platform, updated_at=now();
end $$;
