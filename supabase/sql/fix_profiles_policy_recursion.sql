-- Fix profiles RLS recursion caused by policies querying public.profiles.
-- Run this once in Supabase SQL Editor if you already ran the older profiles SQL.

drop policy if exists "Users can update own profile" on public.profiles;

create policy "Users can update own profile"
on public.profiles
for update
to authenticated
using ((select auth.uid()) = id)
with check ((select auth.uid()) = id);

revoke insert, update on public.profiles from authenticated;

grant insert (id, email, display_name, username, avatar_url, bio)
on public.profiles to authenticated;

grant update (email, display_name, username, avatar_url, bio)
on public.profiles to authenticated;
