-- Create profile rows for users that existed before the profiles trigger.
-- Run this once in Supabase SQL Editor.

insert into public.profiles (
  id,
  email,
  display_name,
  avatar_url
)
select
  users.id,
  users.email,
  coalesce(
    nullif(users.raw_user_meta_data->>'name', ''),
    nullif(users.raw_user_meta_data->>'full_name', ''),
    split_part(coalesce(users.email, ''), '@', 1)
  ) as display_name,
  coalesce(
    nullif(users.raw_user_meta_data->>'avatar_url', ''),
    nullif(users.raw_user_meta_data->>'picture', '')
  ) as avatar_url
from auth.users
where not exists (
  select 1
  from public.profiles
  where profiles.id = users.id
)
on conflict (id) do nothing;
