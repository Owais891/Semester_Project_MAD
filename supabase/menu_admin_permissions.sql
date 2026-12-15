-- Run after schema.sql to configure public menu reads and staff menu editing.
create or replace function public.is_admin()
returns boolean
language sql
stable
as $$
  select coalesce(
    (auth.jwt() -> 'app_metadata' ->> 'role') = 'admin',
    false
  );
$$;

grant usage on schema public to anon, authenticated;
grant execute on function public.is_admin() to authenticated;
grant select on public.menu_items to anon, authenticated;
grant insert, update, delete on public.menu_items to authenticated;

alter table public.menu_items enable row level security;

drop policy if exists "Anyone can read menu" on public.menu_items;
create policy "Anyone can read menu"
on public.menu_items for select
to anon, authenticated
using (not removed);

drop policy if exists "Seed menu once" on public.menu_items;
drop policy if exists "Admins manage menu" on public.menu_items;
create policy "Admins manage menu"
on public.menu_items for all
to authenticated
using (public.is_admin())
with check (public.is_admin());
