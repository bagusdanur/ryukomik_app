-- User XP and reading stats.
-- Run this once in Supabase SQL Editor.

create table if not exists public.user_stats (
  user_id uuid primary key references auth.users(id) on delete cascade,
  xp integer not null default 0 check (xp >= 0),
  total_chapters_read integer not null default 0 check (total_chapters_read >= 0),
  total_comments integer not null default 0 check (total_comments >= 0),
  updated_at timestamptz not null default now()
);

create table if not exists public.user_read_chapters (
  user_id uuid not null references auth.users(id) on delete cascade,
  chapter_slug text not null,
  manga_slug text not null default '',
  read_at timestamptz not null default now(),
  primary key (user_id, chapter_slug)
);

alter table public.user_stats enable row level security;
alter table public.user_read_chapters enable row level security;

drop policy if exists "Users can read own stats" on public.user_stats;
create policy "Users can read own stats"
on public.user_stats
for select
to authenticated
using ((select auth.uid()) = user_id);

drop policy if exists "Users can insert own stats" on public.user_stats;
create policy "Users can insert own stats"
on public.user_stats
for insert
to authenticated
with check ((select auth.uid()) = user_id);

drop policy if exists "Users can update own stats" on public.user_stats;
create policy "Users can update own stats"
on public.user_stats
for update
to authenticated
using ((select auth.uid()) = user_id)
with check ((select auth.uid()) = user_id);

drop policy if exists "Users can read own read chapters" on public.user_read_chapters;
create policy "Users can read own read chapters"
on public.user_read_chapters
for select
to authenticated
using ((select auth.uid()) = user_id);

drop policy if exists "Users can insert own read chapters" on public.user_read_chapters;
create policy "Users can insert own read chapters"
on public.user_read_chapters
for insert
to authenticated
with check ((select auth.uid()) = user_id);

grant select, insert, update on public.user_stats to authenticated;
grant select, insert on public.user_read_chapters to authenticated;

create or replace function public.set_user_stats_updated_at()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists set_user_stats_updated_at on public.user_stats;
create trigger set_user_stats_updated_at
before update on public.user_stats
for each row
execute function public.set_user_stats_updated_at();

revoke execute on function public.set_user_stats_updated_at()
from public, anon, authenticated;

create index if not exists user_read_chapters_user_read_idx
on public.user_read_chapters (user_id, read_at desc);

notify pgrst, 'reload schema';
select pg_notify('pgrst', 'reload schema');
