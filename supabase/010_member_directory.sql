-- Run once in the Supabase SQL editor (after 009). Adds the member-card fields from your original Android app.
alter table profiles
  add column gender text,
  add column dob date,
  add column anniversary date,
  add column gotra text not null default '',
  add column mobile text not null default '',
  add column whatsapp text not null default '',
  add column contact_email text not null default '',
  add column native_address text not null default '',
  add column native_city text not null default '',
  add column native_state text not null default '',
  add column work_address text not null default '',
  add column work_city text not null default '',
  add column work_state text not null default '';
grant insert(gender,dob,anniversary,gotra,mobile,whatsapp,contact_email,native_address,native_city,native_state,work_address,work_city,work_state) on profiles to authenticated;
grant update(gender,dob,anniversary,gotra,mobile,whatsapp,contact_email,native_address,native_city,native_state,work_address,work_city,work_state) on profiles to authenticated;
