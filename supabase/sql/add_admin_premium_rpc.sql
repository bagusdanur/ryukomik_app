-- Admin-only RPC helpers for managing Premium from the Flutter app.
-- Run this in Supabase SQL Editor after create_profiles.sql.

create or replace function public.admin_get_stats()
returns table (
  total_users bigint,
  premium_users bigint,
  lifetime_premium_users bigint,
  expiring_soon_users bigint,
  admin_users bigint,
  active_recent_users bigint
)
language plpgsql
security definer
set search_path = public
as $$
begin
  if not exists (
    select 1
    from public.profiles admin_profile
    where admin_profile.id = (select auth.uid())
      and admin_profile.role = 'admin'
  ) then
    raise exception 'Admin access required.' using errcode = '42501';
  end if;

  return query
  select
    count(*) as total_users,
    count(*) filter (
      where premium_tier = 'premium'
        and (
          premium_expires_at is null
          or premium_expires_at > now()
        )
    ) as premium_users,
    count(*) filter (
      where premium_tier = 'premium'
        and premium_expires_at is null
    ) as lifetime_premium_users,
    count(*) filter (
      where premium_tier = 'premium'
        and premium_expires_at > now()
        and premium_expires_at <= now() + interval '7 days'
    ) as expiring_soon_users,
    count(*) filter (where role = 'admin') as admin_users,
    count(*) filter (where updated_at >= now() - interval '7 days')
      as active_recent_users
  from public.profiles;
end;
$$;

create or replace function public.admin_search_profiles(search_query text default '')
returns table (
  id uuid,
  email text,
  display_name text,
  username text,
  avatar_url text,
  bio text,
  role text,
  premium_tier text,
  premium_expires_at timestamptz,
  created_at timestamptz,
  updated_at timestamptz
)
language plpgsql
security definer
set search_path = public
as $$
declare
  normalized_query text := lower(trim(coalesce(search_query, '')));
begin
  if not exists (
    select 1
    from public.profiles admin_profile
    where admin_profile.id = (select auth.uid())
      and admin_profile.role = 'admin'
  ) then
    raise exception 'Admin access required.' using errcode = '42501';
  end if;

  return query
  select
    p.id,
    p.email,
    p.display_name,
    p.username,
    p.avatar_url,
    p.bio,
    p.role,
    p.premium_tier,
    p.premium_expires_at,
    p.created_at,
    p.updated_at
  from public.profiles p
  where
    normalized_query = ''
    or lower(coalesce(p.email, '')) like '%' || normalized_query || '%'
    or lower(coalesce(p.display_name, '')) like '%' || normalized_query || '%'
    or lower(coalesce(p.username, '')) like '%' || normalized_query || '%'
  order by p.updated_at desc nulls last
  limit 60;
end;
$$;

create or replace function public.admin_set_user_premium(
  target_user_id uuid,
  premium_days integer default 30,
  make_lifetime boolean default false
)
returns table (
  id uuid,
  email text,
  display_name text,
  username text,
  avatar_url text,
  bio text,
  role text,
  premium_tier text,
  premium_expires_at timestamptz,
  created_at timestamptz,
  updated_at timestamptz
)
language plpgsql
security definer
set search_path = public
as $$
begin
  if not exists (
    select 1
    from public.profiles admin_profile
    where admin_profile.id = (select auth.uid())
      and admin_profile.role = 'admin'
  ) then
    raise exception 'Admin access required.' using errcode = '42501';
  end if;

  return query
  update public.profiles p
  set
    premium_tier = 'premium',
    premium_expires_at = case
      when make_lifetime then null
      else now() + make_interval(days => greatest(coalesce(premium_days, 30), 1))
    end,
    updated_at = now()
  where p.id = target_user_id
  returning
    p.id,
    p.email,
    p.display_name,
    p.username,
    p.avatar_url,
    p.bio,
    p.role,
    p.premium_tier,
    p.premium_expires_at,
    p.created_at,
    p.updated_at;
end;
$$;

create or replace function public.admin_revoke_user_premium(target_user_id uuid)
returns table (
  id uuid,
  email text,
  display_name text,
  username text,
  avatar_url text,
  bio text,
  role text,
  premium_tier text,
  premium_expires_at timestamptz,
  created_at timestamptz,
  updated_at timestamptz
)
language plpgsql
security definer
set search_path = public
as $$
begin
  if not exists (
    select 1
    from public.profiles admin_profile
    where admin_profile.id = (select auth.uid())
      and admin_profile.role = 'admin'
  ) then
    raise exception 'Admin access required.' using errcode = '42501';
  end if;

  return query
  update public.profiles p
  set
    premium_tier = 'free',
    premium_expires_at = null,
    updated_at = now()
  where p.id = target_user_id
  returning
    p.id,
    p.email,
    p.display_name,
    p.username,
    p.avatar_url,
    p.bio,
    p.role,
    p.premium_tier,
    p.premium_expires_at,
    p.created_at,
    p.updated_at;
end;
$$;

revoke execute on function public.admin_get_stats()
from public, anon, authenticated;
revoke execute on function public.admin_search_profiles(text)
from public, anon, authenticated;
revoke execute on function public.admin_set_user_premium(uuid, integer, boolean)
from public, anon, authenticated;
revoke execute on function public.admin_revoke_user_premium(uuid)
from public, anon, authenticated;

grant execute on function public.admin_get_stats() to authenticated;
grant execute on function public.admin_search_profiles(text) to authenticated;
grant execute on function public.admin_set_user_premium(uuid, integer, boolean)
to authenticated;
grant execute on function public.admin_revoke_user_premium(uuid)
to authenticated;

-- First admin bootstrap example:
-- update public.profiles
-- set role = 'admin', updated_at = now()
-- where email = 'admin@example.com';
