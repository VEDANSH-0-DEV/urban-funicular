-- Run once in the Supabase SQL editor. Removes the need for invite codes:
-- anyone who signs up gets a profile automatically. The very first account becomes admin.
create function join_community(p_name text,p_role text,p_city text,p_bio text) returns void language plpgsql security definer set search_path=public as $$
begin
 if auth.uid() is null then raise exception 'Please sign in first'; end if;
 insert into profiles(id,name,role,city,bio,is_admin)
 values(auth.uid(), trim(p_name), coalesce(nullif(trim(p_role),''),'Member'), trim(p_city), trim(p_bio), not exists(select 1 from profiles))
 on conflict (id) do nothing;
end $$;

create function handle_new_user() returns trigger language plpgsql security definer set search_path=public as $$
begin
 insert into profiles(id,name,is_admin)
 values(new.id, coalesce(nullif(trim(new.raw_user_meta_data->>'name'),''), split_part(new.email,'@',1)), not exists(select 1 from profiles))
 on conflict (id) do nothing;
 return new;
end $$;
create trigger on_auth_user_created after insert on auth.users for each row execute function handle_new_user();

-- Rescue accounts you already created that are stuck without a profile.
insert into profiles(id,name)
select id, split_part(email,'@',1) from auth.users where id not in (select id from profiles) on conflict do nothing;

-- Make the earliest account (you) the admin.
update profiles set is_admin=true where id=(select id from auth.users order by created_at limit 1);
