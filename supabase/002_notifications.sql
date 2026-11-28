-- Run once in the Supabase SQL editor (after schema.sql).
create table notifications(id bigint generated always as identity primary key, user_id uuid not null references profiles(id) on delete cascade, actor uuid references profiles(id) on delete cascade, kind text not null, read boolean not null default false, created_at timestamptz default now());
create index on notifications(user_id, read);
alter table notifications enable row level security;
create policy n_read on notifications for select using(user_id=auth.uid());
create policy n_upd on notifications for update using(user_id=auth.uid());
revoke update on notifications from authenticated; grant update(read) on notifications to authenticated;
alter publication supabase_realtime add table notifications;

-- Notifications are created by the server, never by the app, so they cannot be faked.
create function notify_like() returns trigger language plpgsql security definer set search_path=public as $$
declare a uuid;
begin
 select author into a from posts where id=new.post_id;
 if a is not null and a<>new.user_id then insert into notifications(user_id,actor,kind) values(a,new.user_id,'like'); end if;
 return new;
end $$;
create trigger t_like after insert on likes for each row execute function notify_like();

create function notify_dm() returns trigger language plpgsql security definer set search_path=public as $$
begin
 if new.recipient is not null and not exists(select 1 from notifications where user_id=new.recipient and actor=new.sender and kind='message' and not read) then
  insert into notifications(user_id,actor,kind) values(new.recipient,new.sender,'message');
 end if;
 return new;
end $$;
create trigger t_dm after insert on messages for each row execute function notify_dm();

create function notify_join() returns trigger language plpgsql security definer set search_path=public as $$
begin
 if new.invited_by is not null then insert into notifications(user_id,actor,kind) values(new.invited_by,new.id,'joined'); end if;
 return new;
end $$;
create trigger t_join after insert on profiles for each row execute function notify_join();
