-- Show bug reports from all users to every signed-in user.
-- Run this once in Supabase SQL Editor if bug_reports already exists.

drop policy if exists "Users can read own bug reports" on public.bug_reports;
drop policy if exists "Users can read all bug reports" on public.bug_reports;

create policy "Users can read all bug reports"
on public.bug_reports
for select
to authenticated
using (true);
