create extension if not exists pgcrypto;

create table if not exists public.bug_reports (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  title text not null check (char_length(trim(title)) >= 3),
  description text not null check (char_length(trim(description)) >= 8),
  status text not null default 'open' check (
    status in ('open', 'in_progress', 'resolved', 'closed')
  ),
  severity text not null default 'low' check (
    severity in ('low', 'medium', 'high')
  ),
  device_info text not null default '',
  app_version text not null default '',
  screenshot_url text not null default '',
  admin_note text not null default '',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.bug_reports
drop constraint if exists bug_reports_severity_check;

alter table public.bug_reports
add constraint bug_reports_severity_check
check (severity in ('low', 'medium', 'high', 'critical'));

create index if not exists bug_reports_user_id_idx
on public.bug_reports(user_id);

create index if not exists bug_reports_status_created_at_idx
on public.bug_reports(status, created_at desc);

alter table public.bug_reports enable row level security;

create or replace function public.set_bug_reports_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists set_bug_reports_updated_at on public.bug_reports;

create trigger set_bug_reports_updated_at
before update on public.bug_reports
for each row
execute function public.set_bug_reports_updated_at();

drop policy if exists "Users can create own bug reports" on public.bug_reports;
drop policy if exists "Users can read own bug reports" on public.bug_reports;
drop policy if exists "Users can read all bug reports" on public.bug_reports;
drop policy if exists "Admins can read all bug reports" on public.bug_reports;
drop policy if exists "Admins can update bug reports" on public.bug_reports;

create policy "Users can create own bug reports"
on public.bug_reports
for insert
to authenticated
with check ((select auth.uid()) = user_id);

create policy "Users can read all bug reports"
on public.bug_reports
for select
to authenticated
using (true);

create policy "Admins can read all bug reports"
on public.bug_reports
for select
to authenticated
using (
  exists (
    select 1
    from public.profiles
    where profiles.id = (select auth.uid())
      and profiles.role = 'admin'
  )
);

create policy "Admins can update bug reports"
on public.bug_reports
for update
to authenticated
using (
  exists (
    select 1
    from public.profiles
    where profiles.id = (select auth.uid())
      and profiles.role = 'admin'
  )
)
with check (
  exists (
    select 1
    from public.profiles
    where profiles.id = (select auth.uid())
      and profiles.role = 'admin'
  )
);
