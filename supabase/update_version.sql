update public.app_config
set
  minimum_version = '1.0.2',
  latest_version = '1.0.2',
  update_url = 'https://www.ryukomik.my.id/apk',
  updated_at = now()
where platform = 'android';