-- Cloud backup for user bookmarks and reading history.
-- Run this once in Supabase SQL Editor.

create table if not exists public.user_bookmarks (
  user_id uuid not null references auth.users(id) on delete cascade,
  slug text not null,
  source text not null default 'kiryuu',
  title text not null default '',
  thumbnail text not null default '',
  type text not null default '',
  status text not null default '',
  chapter_count integer not null default 0,
  updated_at timestamptz not null default now(),
  synced_at timestamptz not null default now(),
  primary key (user_id, source, slug)
);

create table if not exists public.user_reading_history (
  user_id uuid not null references auth.users(id) on delete cascade,
  chapter_slug text not null,
  source text not null default 'kiryuu',
  manga_slug text not null default '',
  manga_title text not null default '',
  thumbnail text not null default '',
  chapter_title text not null default '',
  updated_at timestamptz not null default now(),
  synced_at timestamptz not null default now(),
  primary key (user_id, source, chapter_slug)
);

alter table public.user_bookmarks enable row level security;
alter table public.user_reading_history enable row level security;

drop policy if exists "Users can read own bookmarks" on public.user_bookmarks;
create policy "Users can read own bookmarks"
on public.user_bookmarks
for select
to authenticated
using ((select auth.uid()) = user_id);

drop policy if exists "Users can insert own bookmarks" on public.user_bookmarks;
create policy "Users can insert own bookmarks"
on public.user_bookmarks
for insert
to authenticated
with check ((select auth.uid()) = user_id);

drop policy if exists "Users can update own bookmarks" on public.user_bookmarks;
create policy "Users can update own bookmarks"
on public.user_bookmarks
for update
to authenticated
using ((select auth.uid()) = user_id)
with check ((select auth.uid()) = user_id);

drop policy if exists "Users can delete own bookmarks" on public.user_bookmarks;
create policy "Users can delete own bookmarks"
on public.user_bookmarks
for delete
to authenticated
using ((select auth.uid()) = user_id);

drop policy if exists "Users can read own history" on public.user_reading_history;
create policy "Users can read own history"
on public.user_reading_history
for select
to authenticated
using ((select auth.uid()) = user_id);

drop policy if exists "Users can insert own history" on public.user_reading_history;
create policy "Users can insert own history"
on public.user_reading_history
for insert
to authenticated
with check ((select auth.uid()) = user_id);

drop policy if exists "Users can update own history" on public.user_reading_history;
create policy "Users can update own history"
on public.user_reading_history
for update
to authenticated
using ((select auth.uid()) = user_id)
with check ((select auth.uid()) = user_id);

drop policy if exists "Users can delete own history" on public.user_reading_history;
create policy "Users can delete own history"
on public.user_reading_history
for delete
to authenticated
using ((select auth.uid()) = user_id);

grant select, insert, update, delete on public.user_bookmarks to authenticated;
grant select, insert, update, delete on public.user_reading_history to authenticated;

create index if not exists user_bookmarks_user_updated_idx
on public.user_bookmarks (user_id, updated_at desc);

create index if not exists user_reading_history_user_updated_idx
on public.user_reading_history (user_id, updated_at desc);
