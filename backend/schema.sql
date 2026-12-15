begin;
create schema if not exists app_private;
revoke all on schema app_private from public;

create table if not exists app_private.config (
  platform text primary key check (platform = 'android'),
  minimum_version text not null,
  latest_version text not null,
  update_url text not null,
  message text not null,
  revision integer not null default 1,
  updated_at timestamptz not null default now()
);
insert into app_private.config(platform,minimum_version,latest_version,update_url,message)
values ('android','1.0.0','1.0.2','https://sites.google.com/view/ryukomik/download',
  'Silakan update Ryukomik untuk melanjutkan.') on conflict do nothing;

create table if not exists app_private.announcements (
  id uuid primary key,
  title text not null check (length(title) between 1 and 120),
  message text not null check (length(message) between 1 and 3000),
  audience text not null check (audience in ('all','signed_in')),
  status text not null check (status in ('draft','published','archived')),
  author_id uuid not null,
  published_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  revision integer not null default 1
);
create index if not exists announcements_published on app_private.announcements(published_at desc,id desc)
  where status='published';
create table if not exists app_private.notifications (
  id uuid primary key,
  user_id uuid not null,
  event_key text not null unique,
  title text not null,
  message text not null,
  type text not null check (type in ('system','chapterUpdate')),
  payload jsonb not null default '{}',
  created_at timestamptz not null default now()
);
create index if not exists notifications_user_cursor on app_private.notifications(user_id,created_at desc,id desc);
create table if not exists app_private.notification_reads (
  user_id uuid not null,
  notification_id text not null,
  read_at timestamptz not null default now(),
  primary key(user_id,notification_id)
);
create table if not exists app_private.premium_packages (
  id text primary key,
  title text not null,
  amount integer not null check (amount>0),
  duration_days integer not null check (duration_days between 1 and 3650),
  qris_url text not null,
  active boolean not null default true
);
insert into app_private.premium_packages values
 ('manual_30','Premium 30 Hari',10000,30,'https://ryukomik.my.id/qris10k.jpeg',true)
 on conflict do nothing;
create table if not exists app_private.premium_entitlements (
  user_id uuid primary key,
  expires_at timestamptz,
  lifetime boolean not null default false,
  updated_at timestamptz not null default now()
);
create table if not exists app_private.premium_requests (
  id uuid primary key,
  user_id uuid not null,
  user_name text not null,
  package_id text not null references app_private.premium_packages(id),
  amount integer not null,
  duration_days integer not null,
  proof bytea,
  proof_mime text,
  status text not null default 'pending' check (status in ('pending','approved','rejected')),
  decision_reason text not null default '',
  reviewed_by uuid,
  reviewed_at timestamptz,
  created_at timestamptz not null default now(),
  unique(user_id,id),
  check (proof is null or octet_length(proof)<=2097152)
);
create unique index if not exists premium_one_pending on app_private.premium_requests(user_id) where status='pending';
create index if not exists premium_requests_status on app_private.premium_requests(status,created_at desc,id desc);
create table if not exists app_private.link_requests (
  id uuid primary key,
  app_user_id uuid not null,
  token_hash text not null unique,
  expires_at timestamptz not null,
  status text not null default 'pending' check (status in ('pending','completed')),
  web_user_id uuid,
  created_at timestamptz not null default now()
);
create table if not exists app_private.premium_links (
  app_user_id uuid primary key,
  web_user_id uuid not null unique,
  linked_at timestamptz not null default now()
);
create table if not exists app_private.audit (
  id bigint generated always as identity primary key,
  actor_id uuid not null,
  action text not null,
  target_id text not null,
  details jsonb not null default '{}',
  created_at timestamptz not null default now()
);
create table if not exists app_private.comic_state (
  source text not null,
  slug text not null,
  last_chapter text,
  checked_at timestamptz,
  primary key(source,slug)
);
create table if not exists app_private.comic_subscriptions (
  user_id uuid not null,
  source text not null,
  slug text not null,
  subscribed_at timestamptz not null default now(),
  primary key(user_id,source,slug),
  foreign key(source,slug) references app_private.comic_state(source,slug)
);
create index if not exists comic_subscriptions_comic on app_private.comic_subscriptions(source,slug);
commit;
