-- Run once in the Supabase SQL editor (after 002_notifications.sql).
create table comments(id bigint generated always as identity primary key, post_id bigint not null references posts on delete cascade, author uuid not null default auth.uid() references profiles(id) on delete cascade, body text not null check (length(body) between 1 and 1000), created_at timestamptz default now());
create table stories(id bigint generated always as identity primary key, author uuid not null default auth.uid() references profiles(id) on delete cascade, media_url text not null, created_at timestamptz default now());
create table reels(id bigint generated always as identity primary key, author uuid not null default auth.uid() references profiles(id) on delete cascade, video_url text not null, caption text default '', created_at timestamptz default now());
create table reel_likes(reel_id bigint references reels on delete cascade, user_id uuid default auth.uid() references profiles(id) on delete cascade, primary key(reel_id,user_id));
alter table comments enable row level security; alter table stories enable row level security; alter table reels enable row level security; alter table reel_likes enable row level security;

create policy c_read on comments for select using(is_member());
create policy c_add on comments for insert with check(author=auth.uid() and is_member());
create policy c_del on comments for delete using(author=auth.uid() or is_admin());
-- Stories disappear for everyone after 24 hours (enforced by the database).
create policy s_read on stories for select using(is_member() and created_at > now() - interval '24 hours');
create policy s_add on stories for insert with check(author=auth.uid() and is_member());
create policy s_del on stories for delete using(author=auth.uid() or is_admin());
create policy rl_read on reels for select using(is_member());
create policy rl_add on reels for insert with check(author=auth.uid() and is_member());
create policy rl_del on reels for delete using(author=auth.uid() or is_admin());
create policy rk_read on reel_likes for select using(is_member());
create policy rk_add on reel_likes for insert with check(user_id=auth.uid() and is_member());
create policy rk_del on reel_likes for delete using(user_id=auth.uid());
alter publication supabase_realtime add table comments, reels, reel_likes;

create function notify_comment() returns trigger language plpgsql security definer set search_path=public as $$
declare a uuid;
begin
 select author into a from posts where id=new.post_id;
 if a is not null and a<>new.author then insert into notifications(user_id,actor,kind) values(a,new.author,'comment'); end if;
 return new;
end $$;
create trigger t_comment after insert on comments for each row execute function notify_comment();
