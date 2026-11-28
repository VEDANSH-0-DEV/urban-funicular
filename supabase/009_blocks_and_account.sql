-- Run once in the Supabase SQL editor (after 008). Adds blocking and "delete my account".
create table blocks(blocker uuid not null default auth.uid() references profiles(id) on delete cascade, blocked uuid not null references profiles(id) on delete cascade, created_at timestamptz default now(), primary key(blocker,blocked), check (blocker<>blocked));
alter table blocks enable row level security;
create policy b_read on blocks for select using(blocker=auth.uid());
create policy b_add on blocks for insert with check(blocker=auth.uid() and is_member());
create policy b_del on blocks for delete using(blocker=auth.uid());
grant select, insert, delete on blocks to authenticated;

create function i_blocked(u uuid) returns boolean language sql stable as $$ select exists(select 1 from blocks where blocker=auth.uid() and blocked=u) $$;
-- Private messages cannot cross a block in either direction. Security definer so the blocked person never learns who blocked them.
create function blocked_pair(a uuid, b uuid) returns boolean language sql stable security definer set search_path=public as $$ select exists(select 1 from blocks where (blocker=a and blocked=b) or (blocker=b and blocked=a)) $$;

-- People you block disappear from your feed, comments, reels, stories and chats.
drop policy po_read on posts;         create policy po_read on posts for select using(is_member() and not i_blocked(author));
drop policy c_read on comments;       create policy c_read on comments for select using(is_member() and not i_blocked(author));
drop policy rl_read on reels;         create policy rl_read on reels for select using(is_member() and not i_blocked(author));
drop policy rc_read on reel_comments; create policy rc_read on reel_comments for select using(is_member() and not i_blocked(author));
drop policy s_read on stories;        create policy s_read on stories for select using(is_member() and created_at > now() - interval '24 hours' and not i_blocked(author));
drop policy m_read on messages;       create policy m_read on messages for select using(is_member() and not i_blocked(sender) and (room_id is not null or sender=auth.uid() or recipient=auth.uid()));
drop policy m_add on messages;        create policy m_add on messages for insert with check(sender=auth.uid() and is_member() and (recipient is null or not blocked_pair(sender, recipient)));

-- App stores require an in-app way to delete your account and data.
create function delete_my_account() returns void language plpgsql security definer set search_path=public,auth as $$
begin
 if auth.uid() is null then raise exception 'Not signed in'; end if;
 delete from auth.users where id=auth.uid();
end $$;
grant execute on function delete_my_account() to authenticated;

-- Nightly clean-up of old story/reel files (after deploying the `cleanup` function). Replace the two placeholders, then run:
-- create extension if not exists pg_cron; create extension if not exists pg_net;
-- select cron.schedule('dhartiputra-cleanup','0 3 * * *', $$select net.http_post(url:='https://YOUR-PROJECT.supabase.co/functions/v1/cleanup', headers:='{"Authorization":"Bearer YOUR_CLEANUP_SECRET"}'::jsonb)$$);
