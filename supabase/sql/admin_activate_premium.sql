-- Admin helper SQL for activating Premium manually from Supabase SQL Editor.
-- Replace the email and interval before running.

update public.profiles
set
  premium_tier = 'premium',
  premium_expires_at = now() + interval '30 days',
  updated_at = now()
where email = 'user@example.com';

-- Lifetime Premium example:
-- update public.profiles
-- set premium_tier = 'premium',
--     premium_expires_at = null,
--     updated_at = now()
-- where email = 'user@example.com';

-- Revoke Premium example:
-- update public.profiles
-- set premium_tier = 'free',
--     premium_expires_at = null,
--     updated_at = now()
-- where email = 'user@example.com';
