-- Add reply support to existing comments table.
-- Run this if comments already existed before parent_id was added.

alter table public.comments
add column if not exists parent_id uuid references public.comments(id) on delete cascade;

create index if not exists comments_parent_created_idx
on public.comments (parent_id, created_at asc);

notify pgrst, 'reload schema';
select pg_notify('pgrst', 'reload schema');
