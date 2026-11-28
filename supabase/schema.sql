-- Run once in the Supabase SQL editor.
create table profiles(id uuid primary key references auth.users on delete cascade, name text not null, role text default 'Member', city text default '', bio text default '', tags text[] default '{}', photo text, invited_by uuid, is_admin boolean default false, created_at timestamptz default now());
create table invites(code text primary key, created_by uuid references profiles(id), used_by uuid references profiles(id), used_at timestamptz, created_at timestamptz default now());
create table rooms(id uuid primary key default gen_random_uuid(), name text not null);
create table posts(id bigint generated always as identity primary key, author uuid not null default auth.uid() references profiles(id) on delete cascade, room_id uuid references rooms(id), body text, media_url text, created_at timestamptz default now());
create table likes(post_id bigint references posts on delete cascade, user_id uuid default auth.uid() references profiles(id) on delete cascade, primary key(post_id,user_id));
create table messages(id bigint generated always as identity primary key, room_id uuid references rooms(id), sender uuid not null default auth.uid() references profiles(id) on delete cascade, recipient uuid references profiles(id), body text not null, created_at timestamptz default now(), check ((room_id is null) <> (recipient is null)));

create function is_member() returns boolean language sql security definer stable set search_path=public as $$ select exists(select 1 from profiles where id=auth.uid()) $$;
create function is_admin() returns boolean language sql security definer stable set search_path=public as $$ select coalesce((select is_admin from profiles where id=auth.uid()),false) $$;

-- Invite redemption happens on the server, so codes cannot be bypassed from the app.
create function join_with_invite(p_code text,p_name text,p_role text,p_city text,p_bio text) returns void language plpgsql security definer set search_path=public as $$
declare inv invites;
begin
 if auth.uid() is null then raise exception 'Please sign in first'; end if;
 if exists(select 1 from profiles where id=auth.uid()) then raise exception 'You are already a member'; end if;
 select * into inv from invites where code=upper(trim(p_code)) and used_by is null for update;
 if not found then raise exception 'That invite code is invalid or already used'; end if;
 insert into profiles(id,name,role,city,bio,invited_by) values(auth.uid(),trim(p_name),coalesce(nullif(trim(p_role),''),'Member'),trim(p_city),trim(p_bio),inv.created_by);
 update invites set used_by=auth.uid(),used_at=now() where code=inv.code;
end $$;

alter table profiles enable row level security; alter table invites enable row level security; alter table rooms enable row level security;
alter table posts enable row level security; alter table likes enable row level security; alter table messages enable row level security;
revoke update on profiles from authenticated; grant update(name,role,city,bio,tags,photo) on profiles to authenticated;

create policy p_read on profiles for select using(is_member());
create policy p_upd on profiles for update using(id=auth.uid());
create policy p_del on profiles for delete using(is_admin());
create policy i_read on invites for select using(created_by=auth.uid() or is_admin());
create policy i_add on invites for insert with check(created_by=auth.uid() and is_member() and (is_admin() or (select count(*) from invites where created_by=auth.uid())<3));
create policy r_read on rooms for select using(is_member());
create policy r_add on rooms for all using(is_admin()) with check(is_admin());
create policy po_read on posts for select using(is_member());
create policy po_add on posts for insert with check(author=auth.uid() and is_member());
create policy po_del on posts for delete using(author=auth.uid() or is_admin());
create policy l_read on likes for select using(is_member());
create policy l_add on likes for insert with check(user_id=auth.uid() and is_member());
create policy l_del on likes for delete using(user_id=auth.uid());
-- Private DMs: only the sender and recipient can read them. Room messages are visible to members.
create policy m_read on messages for select using(is_member() and (room_id is not null or sender=auth.uid() or recipient=auth.uid()));
create policy m_add on messages for insert with check(sender=auth.uid() and is_member());

alter publication supabase_realtime add table posts, likes, messages;
insert into storage.buckets(id,name,public) values('media','media',true) on conflict do nothing;
create policy media_up on storage.objects for insert to authenticated with check(bucket_id='media' and is_member());

-- Starter data
insert into rooms(name) values ('Gaon Chaupal'),('Kheti & Land'),('Kala & Kaarigari'),('Vyapar & Jobs');
insert into invites(code) values ('DHARTI-2026'),('GAON-FIRST'),('MITTI-777');
-- After you join, make yourself admin:  update profiles set is_admin=true where name='YOUR NAME';
