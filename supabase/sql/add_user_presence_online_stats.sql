-- Online user heartbeat for beta testing.
-- Run this once in Supabase SQL Editor after create_profiles.sql and add_admin_premium_rpc.sql.

create table if not exists public.user_presence (
  user_id uuid primary key references auth.users(id) on delete cascade,
  last_seen_at timestamptz not null default now(),
  app_version text not null default '',
  platform text not null default ''
);

alter table public.user_presence enable row level security;

drop policy if exists "Users can read own presence" on public.user_presence;
create policy "Users can read own presence"
on public.user_presence
for select
to authenticated
using ((select auth.uid()) = user_id);

drop policy if exists "Users can insert own presence" on public.user_presence;
create policy "Users can insert own presence"
on public.user_presence
for insert
to authenticated
with check ((select auth.uid()) = user_id);

drop policy if exists "Users can update own presence" on public.user_presence;
create policy "Users can update own presence"
on public.user_presence
for update
to authenticated
using ((select auth.uid()) = user_id)
with check ((select auth.uid()) = user_id);

grant select, insert, update on public.user_presence to authenticated;

create index if not exists user_presence_last_seen_at_idx
on public.user_presence (last_seen_at desc);

drop function if exists public.admin_get_stats();

create or replace function public.admin_get_stats()
returns table (
  total_users bigint,
  premium_users bigint,
  lifetime_premium_users bigint,
  expiring_soon_users bigint,
  admin_users bigint,
  active_recent_users bigint,
  online_users bigint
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
      as active_recent_users,
    (
      select count(*)
      from public.user_presence presence
      where presence.last_seen_at >= now() - interval '90 seconds'
    ) as online_users
  from public.profiles;
end;
$$;

revoke execute on function public.admin_get_stats() from public, anon, authenticated;
grant execute on function public.admin_get_stats() to authenticated;
