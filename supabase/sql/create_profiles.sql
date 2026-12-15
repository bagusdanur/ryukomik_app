-- RYUKOMIK profiles table
-- Focus: user identity data only. App settings should live in separate tables.
-- Run this in Supabase SQL Editor.

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text,
  display_name text,
  username text unique,
  avatar_url text,
  bio text,
  role text not null default 'user'
    check (role in ('user', 'admin')),
  premium_tier text not null default 'free'
    check (premium_tier in ('free', 'premium')),
  premium_expires_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.profiles enable row level security;

drop policy if exists "Users can read own profile" on public.profiles;
create policy "Users can read own profile"
on public.profiles
for select
to authenticated
using ((select auth.uid()) = id);

drop policy if exists "Users can insert own profile" on public.profiles;
create policy "Users can insert own profile"
on public.profiles
for insert
to authenticated
with check ((select auth.uid()) = id);

drop policy if exists "Users can update own profile" on public.profiles;
create policy "Users can update own profile"
on public.profiles
for update
to authenticated
using ((select auth.uid()) = id)
with check ((select auth.uid()) = id);

grant select on public.profiles to authenticated;
grant insert (id, email, display_name, username, avatar_url, bio)
on public.profiles to authenticated;
grant update (email, display_name, username, avatar_url, bio)
on public.profiles to authenticated;

create or replace function public.set_profile_updated_at()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists set_profiles_updated_at on public.profiles;
create trigger set_profiles_updated_at
before update on public.profiles
for each row
execute function public.set_profile_updated_at();

create or replace function public.handle_new_user_profile()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (
    id,
    email,
    display_name,
    avatar_url
  )
  values (
    new.id,
    new.email,
    coalesce(
      nullif(new.raw_user_meta_data->>'name', ''),
      nullif(new.raw_user_meta_data->>'full_name', ''),
      split_part(coalesce(new.email, ''), '@', 1)
    ),
    coalesce(
      nullif(new.raw_user_meta_data->>'avatar_url', ''),
      nullif(new.raw_user_meta_data->>'picture', '')
    )
  )
  on conflict (id) do update
  set
    email = excluded.email,
    display_name = coalesce(public.profiles.display_name, excluded.display_name),
    avatar_url = coalesce(public.profiles.avatar_url, excluded.avatar_url),
    updated_at = now();

  return new;
end;
$$;

drop trigger if exists on_auth_user_created_create_profile on auth.users;
create trigger on_auth_user_created_create_profile
after insert on auth.users
for each row
execute function public.handle_new_user_profile();

revoke execute on function public.set_profile_updated_at() from public, anon, authenticated;
revoke execute on function public.handle_new_user_profile() from public, anon, authenticated;

create index if not exists profiles_username_idx on public.profiles (username);
create unique index if not exists profiles_username_lower_unique_idx
on public.profiles (lower(trim(username)))
where username is not null;
create index if not exists profiles_role_idx on public.profiles (role);
create index if not exists profiles_premium_tier_idx on public.profiles (premium_tier);
create index if not exists profiles_premium_expires_at_idx
on public.profiles (premium_expires_at desc);
create index if not exists profiles_updated_at_idx on public.profiles (updated_at desc);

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
