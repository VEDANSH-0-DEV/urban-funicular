-- Run once in the Supabase SQL editor. Fixes "permission denied for table ..." errors.
-- Newer Supabase projects don't give signed-in users access to tables you create yourself.
-- Row-level security still decides WHICH rows each person can see or change.
grant usage on schema public to anon, authenticated;
grant select, insert, update, delete on all tables in schema public to authenticated;
grant usage, select on all sequences in schema public to authenticated;
grant execute on all functions in schema public to authenticated;

-- Re-apply the safety limits (the grant above resets them).
revoke insert, update on profiles from authenticated;
grant insert(id,name,role,city,bio,tags,photo) on profiles to authenticated;
grant update(name,role,city,bio,tags,photo) on profiles to authenticated;
revoke update on posts from authenticated;
grant update(pinned) on posts to authenticated;
revoke insert, update, delete on notifications from authenticated;
grant update(read) on notifications to authenticated;
