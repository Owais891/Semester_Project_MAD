create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text,
  full_name text not null default '',
  phone text not null default '',
  payment_method text not null default 'Cash on delivery',
  order_updates boolean not null default true,
  offers_and_news boolean not null default false,
  updated_at timestamptz not null default now()
);

create table if not exists public.menu_items (
  name text primary key,
  category text not null,
  description text not null,
  price integer not null check (price >= 1),
  image_url text not null,
  badge text,
  rating double precision not null default 4.8,
  removed boolean not null default false,
  updated_at timestamptz not null default now()
);

create table if not exists public.cart_items (
  user_id uuid not null references auth.users(id) on delete cascade,
  item_name text not null,
  quantity integer not null check (quantity > 0),
  updated_at timestamptz not null default now(),
  primary key (user_id, item_name)
);

create table if not exists public.favorites (
  user_id uuid not null references auth.users(id) on delete cascade,
  item_name text not null,
  created_at timestamptz not null default now(),
  primary key (user_id, item_name)
);

-- Cart and favorite rows can be saved before staff seeds the cloud menu.
alter table public.cart_items
  drop constraint if exists cart_items_item_name_fkey;
alter table public.favorites
  drop constraint if exists favorites_item_name_fkey;

create table if not exists public.saved_addresses (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  label text not null,
  details text not null,
  created_at timestamptz not null default now()
);

create table if not exists public.orders (
  id text primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  customer_email text not null,
  customer_name text not null,
  phone text not null,
  address text not null,
  payment_method text not null,
  subtotal integer not null,
  delivery_fee integer not null,
  status text not null default 'Confirmed',
  placed_at timestamptz not null default now()
);

create table if not exists public.order_items (
  order_id text not null references public.orders(id) on delete cascade,
  item_name text not null,
  quantity integer not null check (quantity > 0),
  unit_price integer not null check (unit_price >= 1),
  primary key (order_id, item_name)
);

-- PostgREST roles need SQL privileges in addition to passing RLS policies.
grant usage on schema public to anon, authenticated;

grant select on public.menu_items to anon, authenticated;
grant insert, update, delete on public.menu_items to authenticated;

grant select, insert, update, delete on public.profiles to authenticated;
grant select, insert, update, delete on public.cart_items to authenticated;
grant select, insert, update, delete on public.favorites to authenticated;
grant select, insert, update, delete on public.saved_addresses to authenticated;
grant select, insert on public.orders to authenticated;
revoke update on public.orders from authenticated;
grant update (status) on public.orders to authenticated;
grant select, insert on public.order_items to authenticated;

-- Keep the app's menu and order subscriptions working on Supabase Realtime.
do $$
begin
  if exists (
    select 1 from pg_publication where pubname = 'supabase_realtime'
  ) then
    if not exists (
      select 1 from pg_publication_tables
      where pubname = 'supabase_realtime'
        and schemaname = 'public'
        and tablename = 'menu_items'
    ) then
      execute 'alter publication supabase_realtime add table public.menu_items';
    end if;

    if not exists (
      select 1 from pg_publication_tables
      where pubname = 'supabase_realtime'
        and schemaname = 'public'
        and tablename = 'orders'
    ) then
      execute 'alter publication supabase_realtime add table public.orders';
    end if;
  end if;
end;
$$;

alter table public.profiles enable row level security;
alter table public.menu_items enable row level security;
alter table public.cart_items enable row level security;
alter table public.favorites enable row level security;
alter table public.saved_addresses enable row level security;
alter table public.orders enable row level security;
alter table public.order_items enable row level security;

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

grant execute on function public.is_admin() to authenticated;

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, email, full_name)
  values (
    new.id,
    new.email,
    coalesce(new.raw_user_meta_data ->> 'full_name', '')
  )
  on conflict (id) do update
  set email = excluded.email;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
after insert on auth.users
for each row execute procedure public.handle_new_user();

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

drop policy if exists "Users read own profile" on public.profiles;
drop policy if exists "Users manage own profile" on public.profiles;
create policy "Users manage own profile"
on public.profiles for all
to authenticated
using (auth.uid() = id)
with check (auth.uid() = id);

drop policy if exists "Users manage cart" on public.cart_items;
create policy "Users manage cart"
on public.cart_items for all
to authenticated
using (auth.uid() = user_id)
with check (auth.uid() = user_id);

drop policy if exists "Users manage favorites" on public.favorites;
create policy "Users manage favorites"
on public.favorites for all
to authenticated
using (auth.uid() = user_id)
with check (auth.uid() = user_id);

drop policy if exists "Users manage addresses" on public.saved_addresses;
create policy "Users manage addresses"
on public.saved_addresses for all
to authenticated
using (auth.uid() = user_id)
with check (auth.uid() = user_id);

drop policy if exists "Users read own orders" on public.orders;
create policy "Users read own orders"
on public.orders for select
to authenticated
using (auth.uid() = user_id or public.is_admin());

drop policy if exists "Users create own orders" on public.orders;
create policy "Users create own orders"
on public.orders for insert
to authenticated
with check (auth.uid() = user_id and status = 'Confirmed');

drop policy if exists "Admins update orders" on public.orders;
create policy "Admins update orders"
on public.orders for update
to authenticated
using (public.is_admin())
with check (public.is_admin());

drop policy if exists "Users cancel own confirmed orders" on public.orders;
create policy "Users cancel own confirmed orders"
on public.orders for update
to authenticated
using (auth.uid() = user_id and status = 'Confirmed')
with check (auth.uid() = user_id and status = 'Cancelled');

drop policy if exists "Users read own order items" on public.order_items;
create policy "Users read own order items"
on public.order_items for select
to authenticated
using (
  exists (
    select 1
    from public.orders o
    where o.id = order_id
      and (o.user_id = auth.uid() or public.is_admin())
  )
);

drop policy if exists "Users create own order items" on public.order_items;
create policy "Users create own order items"
on public.order_items for insert
to authenticated
with check (
  exists (
    select 1
    from public.orders o
    where o.id = order_id and o.user_id = auth.uid()
  )
);
