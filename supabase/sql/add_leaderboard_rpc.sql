-- Public leaderboard for XP and chapter reading stats.
-- Run this once in Supabase SQL Editor after create_user_stats.sql and create_profiles.sql.

create or replace function public.get_leaderboard(limit_count integer default 50)
returns table (
  rank integer,
  user_id uuid,
  display_name text,
  username text,
  avatar_url text,
  xp integer,
  total_chapters_read integer,
  total_comments integer,
  updated_at timestamptz
)
language sql
stable
security definer
set search_path = public
as $$
  with ranked_stats as (
    select
      row_number() over (
        order by
          stats.xp desc,
          stats.total_chapters_read desc,
          stats.updated_at asc,
          stats.user_id asc
      )::integer as rank,
      stats.user_id,
      coalesce(nullif(trim(profiles.display_name), ''), 'Reader') as display_name,
      coalesce(nullif(trim(profiles.username), ''), '') as username,
      coalesce(nullif(trim(profiles.avatar_url), ''), '') as avatar_url,
      stats.xp,
      stats.total_chapters_read,
      stats.total_comments,
      stats.updated_at
    from public.user_stats as stats
    left join public.profiles
      on profiles.id = stats.user_id
    where stats.xp > 0
       or stats.total_chapters_read > 0
       or stats.total_comments > 0
  )
  select
    ranked_stats.rank,
    ranked_stats.user_id,
    ranked_stats.display_name,
    ranked_stats.username,
    ranked_stats.avatar_url,
    ranked_stats.xp,
    ranked_stats.total_chapters_read,
    ranked_stats.total_comments,
    ranked_stats.updated_at
  from ranked_stats
  order by ranked_stats.rank
  limit greatest(1, least(coalesce(limit_count, 50), 100));
$$;

revoke execute on function public.get_leaderboard(integer)
from public, anon, authenticated;

grant execute on function public.get_leaderboard(integer)
to authenticated;

notify pgrst, 'reload schema';
select pg_notify('pgrst', 'reload schema');
