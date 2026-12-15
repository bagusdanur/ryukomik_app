-- Add updated_at automation for editable comments.

create or replace function public.set_comment_updated_at()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists set_comments_updated_at on public.comments;
create trigger set_comments_updated_at
before update on public.comments
for each row
execute function public.set_comment_updated_at();

revoke execute on function public.set_comment_updated_at()
from public, anon, authenticated;

notify pgrst, 'reload schema';
select pg_notify('pgrst', 'reload schema');
