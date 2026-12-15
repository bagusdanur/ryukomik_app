-- Admin RPC to update public.app_config (Force Update / Version / Download Link)
-- directly from the Ryukomik Admin Dashboard.
-- Run this once in Supabase SQL Editor after supabase/app_config_force_update.sql.

drop function if exists public.admin_update_app_config(text, text, text, text, text);

create or replace function public.admin_update_app_config(
  target_platform text default 'android',
  new_minimum_version text default '1.0.0',
  new_latest_version text default '1.0.0',
  new_update_url text default '',
  new_message text default ''
)
returns table (
  platform text,
  minimum_version text,
  latest_version text,
  update_url text,
  message text,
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

  insert into public.app_config (
    platform,
    minimum_version,
    latest_version,
    update_url,
    message,
    updated_at
  ) values (
    coalesce(nullif(trim(target_platform), ''), 'android'),
    coalesce(nullif(trim(new_minimum_version), ''), '1.0.0'),
    coalesce(nullif(trim(new_latest_version), ''), '1.0.0'),
    coalesce(trim(new_update_url), ''),
    coalesce(trim(new_message), ''),
    now()
  )
  on conflict (platform) do update set
    minimum_version = excluded.minimum_version,
    latest_version = excluded.latest_version,
    update_url = excluded.update_url,
    message = excluded.message,
    updated_at = now();

  return query
  select
    cfg.platform,
    cfg.minimum_version,
    cfg.latest_version,
    cfg.update_url,
    cfg.message,
    cfg.updated_at
  from public.app_config cfg
  where cfg.platform = coalesce(nullif(trim(target_platform), ''), 'android');
end;
$$;

revoke execute on function public.admin_update_app_config(text, text, text, text, text) from public, anon, authenticated;
grant execute on function public.admin_update_app_config(text, text, text, text, text) to authenticated;
