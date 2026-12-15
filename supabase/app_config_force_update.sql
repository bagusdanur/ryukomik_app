create table if not exists public.app_config (
  platform text primary key,
  minimum_version text not null default '1.0.0',
  latest_version text not null default '1.0.0',
  update_url text not null default 'https://sites.google.com/view/ryukomik/download',
  message text not null default 'Versi Ryukomik yang kamu gunakan sudah tidak didukung. Silakan update untuk melanjutkan.',
  updated_at timestamptz not null default now()
);

alter table public.app_config enable row level security;

drop policy if exists "Anyone can read app config" on public.app_config;

create policy "Anyone can read app config"
on public.app_config
for select
to anon, authenticated
using (true);

insert into public.app_config (
  platform,
  minimum_version,
  latest_version,
  update_url,
  message
) values (
  'android',
  '1.0.0',
  '1.0.0',
  'https://sites.google.com/view/ryukomik/download',
  'Versi Ryukomik yang kamu gunakan sudah tidak didukung. Silakan update untuk melanjutkan.'
)
on conflict (platform) do update set
  minimum_version = excluded.minimum_version,
  latest_version = excluded.latest_version,
  update_url = excluded.update_url,
  message = excluded.message,
  updated_at = now();
