-- Add source support to cloud backup tables.
-- Run this once if the backup tables already exist.

alter table public.user_bookmarks
add column if not exists source text not null default 'kiryuu';

alter table public.user_reading_history
add column if not exists source text not null default 'kiryuu';

alter table public.user_bookmarks
drop constraint if exists user_bookmarks_pkey;

alter table public.user_bookmarks
add constraint user_bookmarks_pkey primary key (user_id, source, slug);

alter table public.user_reading_history
drop constraint if exists user_reading_history_pkey;

alter table public.user_reading_history
add constraint user_reading_history_pkey primary key (
  user_id,
  source,
  chapter_slug
);
