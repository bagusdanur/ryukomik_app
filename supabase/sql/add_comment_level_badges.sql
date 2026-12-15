-- Add comment author level snapshot for small level badges in comments.
-- Run this once in Supabase SQL Editor if comments table already exists.

alter table public.comments
add column if not exists author_level integer not null default 1,
add column if not exists author_rank_title text not null default 'Reader';

do $$
begin
  if to_regclass('public.user_stats') is not null then
    update public.comments as comments
    set
      author_level = (stats.xp / 100) + 1,
      author_rank_title = case
        when (stats.xp / 100) + 1 >= 20 then 'Veteran'
        when (stats.xp / 100) + 1 >= 10 then 'Hunter'
        when (stats.xp / 100) + 1 >= 5 then 'Regular'
        else 'Reader'
      end
    from public.user_stats as stats
    where comments.user_id = stats.user_id;
  end if;
end $$;

notify pgrst, 'reload schema';
select pg_notify('pgrst', 'reload schema');
