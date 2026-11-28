-- Run once in the Supabase SQL editor. People now enter just a name; no email or password.
-- Also turn ON: Authentication > Sign In / Providers > "Allow anonymous sign-ins".

-- Let a signed-in person create their own profile (and nothing more privileged).
revoke insert on profiles from authenticated;
grant insert(id,name,role,city,bio,tags,photo) on profiles to authenticated;
create policy p_ins on profiles for insert with check(id=auth.uid());

-- The very first profile becomes admin; nobody can grant themselves a role on sign-up.
create function first_is_admin() returns trigger language plpgsql security definer set search_path=public as $$
begin
 new.is_admin := not exists(select 1 from profiles);
 new.is_moderator := false;
 return new;
end $$;
create trigger t_first_admin before insert on profiles for each row execute function first_is_admin();
