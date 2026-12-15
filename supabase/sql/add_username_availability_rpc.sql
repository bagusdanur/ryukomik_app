-- Check username availability without exposing other users' profile rows.
-- Run this once in Supabase SQL Editor.

create unique index if not exists profiles_username_lower_unique_idx
on public.profiles (lower(trim(username)))
where username is not null;

create or replace function public.is_username_available(check_username text)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select
    nullif(trim(check_username), '') is null
    or not exists (
      select 1
      from public.profiles
      where lower(trim(username)) = lower(trim(check_username))
        and id <> (select auth.uid())
    );
$$;

revoke execute on function public.is_username_available(text)
from public, anon, authenticated;

grant execute on function public.is_username_available(text)
to authenticated;
