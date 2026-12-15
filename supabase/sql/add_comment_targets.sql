-- Split comment target into target_slug and target_type, then remove legacy manga_slug.
-- Run this once in Supabase SQL Editor if comments table already exists.

alter table public.comments
add column if not exists target_slug text,
add column if not exists target_type text not null default 'komik';

update public.comments
set target_slug = coalesce(target_slug, manga_slug, '')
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

create index if not exists comments_target_created_idx
on public.comments (target_type, target_slug, created_at desc);

drop index if exists public.comments_manga_created_idx;

alter table public.comments
drop column if exists manga_slug;

notify pgrst, 'reload schema';
select pg_notify('pgrst', 'reload schema');
