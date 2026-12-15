-- Manga comments.
-- Run this once in Supabase SQL Editor.

create table if not exists public.comments (
  id uuid primary key default gen_random_uuid(),
  parent_id uuid references public.comments(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  target_slug text not null,
  target_type text not null default 'komik',
  content text not null,
  author_display_name text not null default '',
  author_username text not null default '',
  author_avatar_url text not null default '',
  author_level integer not null default 1,
  author_rank_title text not null default 'Reader',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint comments_content_length check (
    char_length(trim(content)) between 1 and 500
  ),
  constraint comments_target_type_check check (
    target_type in ('komik', 'chapter')
  )
);

alter table public.comments
add column if not exists parent_id uuid references public.comments(id) on delete cascade,
add column if not exists target_slug text,
add column if not exists target_type text not null default 'komik',
add column if not exists author_display_name text not null default '',
add column if not exists author_username text not null default '',
add column if not exists author_avatar_url text not null default '',
add column if not exists author_level integer not null default 1,
add column if not exists author_rank_title text not null default 'Reader';

update public.comments
set target_slug = coalesce(target_slug, '')
where target_slug is null or trim(target_slug) = '';

alter table public.comments
alter column target_slug set not null;

do $$
begin
  alter table public.comments
  add constraint comments_target_type_check
  check (target_type in ('komik', 'chapter'));
exception
  when duplicate_object then null;
end $$;

alter table public.comments enable row level security;

drop policy if exists "Anyone can read comments" on public.comments;
create policy "Anyone can read comments"
on public.comments
for select
to anon, authenticated
using (true);

drop policy if exists "Users can insert own comments" on public.comments;
create policy "Users can insert own comments"
on public.comments
for insert
to authenticated
with check ((select auth.uid()) = user_id);

drop policy if exists "Users can update own comments" on public.comments;
create policy "Users can update own comments"
on public.comments
for update
to authenticated
using ((select auth.uid()) = user_id)
with check ((select auth.uid()) = user_id);

drop policy if exists "Users can delete own comments" on public.comments;
create policy "Users can delete own comments"
on public.comments
for delete
to authenticated
using ((select auth.uid()) = user_id);

grant select on public.comments to anon;
grant select, insert, update, delete on public.comments to authenticated;

create or replace function public.set_comment_updated_at()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists set_comments_updated_at on public.comments;
create trigger set_comments_updated_at
before update on public.comments
for each row
execute function public.set_comment_updated_at();

revoke execute on function public.set_comment_updated_at()
from public, anon, authenticated;

create index if not exists comments_target_created_idx
on public.comments (target_type, target_slug, created_at desc);

create index if not exists comments_parent_created_idx
on public.comments (parent_id, created_at asc);

create index if not exists comments_user_created_idx
on public.comments (user_id, created_at desc);

notify pgrst, 'reload schema';
select pg_notify('pgrst', 'reload schema');
