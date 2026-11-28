-- Run once in the Supabase SQL editor (after 004_push_voice.sql).
-- Roles: member < moderator < admin. Only an admin can change roles (through set_moderator).
alter table profiles add column is_moderator boolean not null default false;
create function is_mod() returns boolean language sql security definer stable set search_path=public as $$ select coalesce((select is_admin or is_moderator from profiles where id=auth.uid()),false) $$;
create function set_moderator(p_user uuid, p_on boolean) returns void language plpgsql security definer set search_path=public as $$
begin
 if not is_admin() then raise exception 'Admins only'; end if;
 update profiles set is_moderator=p_on where id=p_user;
end $$;

-- Moderators can remove content.
drop policy po_del on posts; create policy po_del on posts for delete using(author=auth.uid() or is_mod());
drop policy c_del on comments; create policy c_del on comments for delete using(author=auth.uid() or is_mod());
drop policy rl_del on reels; create policy rl_del on reels for delete using(author=auth.uid() or is_mod());
drop policy rc_del on reel_comments; create policy rc_del on reel_comments for delete using(author=auth.uid() or is_mod());
drop policy s_del on stories; create policy s_del on stories for delete using(author=auth.uid() or is_mod());

-- Pinned posts: only moderators/admins may change the pin.
alter table posts add column pinned boolean not null default false;
revoke update on posts from authenticated; grant update(pinned) on posts to authenticated;
create policy po_pin on posts for update using(is_mod()) with check(is_mod());

-- Deleting a room keeps its posts (room cleared) and removes its chat messages.
alter table posts drop constraint posts_room_id_fkey, add constraint posts_room_id_fkey foreign key (room_id) references rooms(id) on delete set null;
alter table messages drop constraint messages_room_id_fkey, add constraint messages_room_id_fkey foreign key (room_id) references rooms(id) on delete cascade;

-- Reports
create table reports(id bigint generated always as identity primary key, reporter uuid not null default auth.uid() references profiles(id) on delete cascade, post_id bigint not null references posts on delete cascade, reason text not null default '', resolved boolean not null default false, created_at timestamptz default now());
alter table reports enable row level security;
create policy rp_add on reports for insert with check(reporter=auth.uid() and is_member());
create policy rp_read on reports for select using(is_mod());
create policy rp_upd on reports for update using(is_mod());

-- Events
create table events(id bigint generated always as identity primary key, created_by uuid not null default auth.uid() references profiles(id) on delete cascade, title text not null check (length(title) between 1 and 120), place text default '', details text default '', starts_at timestamptz not null, created_at timestamptz default now());
create table event_rsvps(event_id bigint references events on delete cascade, user_id uuid default auth.uid() references profiles(id) on delete cascade, status text not null check (status in ('going','maybe')), primary key(event_id,user_id));
alter table events enable row level security; alter table event_rsvps enable row level security;
create policy e_read on events for select using(is_member());
create policy e_add on events for insert with check(created_by=auth.uid() and is_member());
create policy e_del on events for delete using(created_by=auth.uid() or is_mod());
create policy er_read on event_rsvps for select using(is_member());
create policy er_add on event_rsvps for insert with check(user_id=auth.uid() and is_member());
create policy er_upd on event_rsvps for update using(user_id=auth.uid());
create policy er_del on event_rsvps for delete using(user_id=auth.uid());
alter publication supabase_realtime add table events, event_rsvps;
