-- Run once in the Supabase SQL Editor. Safe to run again.
-- DirectBite works in one town. This keeps shops and deliveries inside it,
-- whatever an app sends. The town's centre and size are changed in the Admin
-- portal, under "Delivery area".
begin;

-- 1. The town. One row only.
create table if not exists public.service_area (
  id smallint primary key default 1 check (id = 1),
  name text not null check (length(trim(name)) between 2 and 60),
  lat double precision not null check (lat between -90 and 90),
  lng double precision not null check (lng between -180 and 180),
  radius_m integer not null check (radius_m between 500 and 50000),
  updated_at timestamptz not null default now()
);

insert into public.service_area (id, name, lat, lng, radius_m)
values (1, 'Qila Didar Singh', 32.1340, 74.0145, 3000)
on conflict (id) do nothing;

alter table public.service_area enable row level security;
grant select on public.service_area to anon, authenticated;
grant update on public.service_area to authenticated;

drop policy if exists "Everyone can see the service area" on public.service_area;
create policy "Everyone can see the service area"
  on public.service_area for select using (true);

drop policy if exists "Admins change the service area" on public.service_area;
create policy "Admins change the service area"
  on public.service_area for update to authenticated
  using (public.is_admin()) with check (public.is_admin());

-- Whether a place is inside the town, by distance from its centre.
create or replace function public.in_service_area(p_lat double precision, p_lng double precision)
returns boolean
language sql stable security definer set search_path = ''
as $$
  select coalesce((
    select 2 * 6371000 * asin(least(1, sqrt(
      power(sin(radians(p_lat - a.lat) / 2), 2)
      + cos(radians(a.lat)) * cos(radians(p_lat))
        * power(sin(radians(p_lng - a.lng) / 2), 2)
    ))) <= a.radius_m
    from public.service_area a where a.id = 1
  ), false);
$$;

-- 2. Shops.
alter table public.restaurants
  add column if not exists lat double precision,
  add column if not exists lng double precision;
grant select (lat, lng) on public.restaurants to anon, authenticated;
grant insert (lat, lng), update (lat, lng) on public.restaurants to authenticated;

create or replace function public.check_restaurant_location()
returns trigger
language plpgsql security definer set search_path = ''
as $$
declare
  town text := (select name from public.service_area where id = 1);
  moved boolean := tg_op = 'INSERT'
    or new.lat is distinct from old.lat or new.lng is distinct from old.lng;
  goes_live boolean := new.platform_status = 'active'
    and (tg_op = 'INSERT' or old.platform_status is distinct from 'active');
begin
  -- Shops from before this rule keep working until they are moved or approved.
  if not moved and not goes_live then
    return new;
  end if;
  if new.lat is null or new.lng is null then
    raise exception 'Mark the restaurant on the map first. It must be in %.', town
      using errcode = 'P0001';
  end if;
  if not public.in_service_area(new.lat, new.lng) then
    raise exception 'This restaurant is outside %.', town using errcode = 'P0001';
  end if;
  return new;
end;
$$;

drop trigger if exists check_restaurant_location on public.restaurants;
create trigger check_restaurant_location
  before insert or update on public.restaurants
  for each row execute function public.check_restaurant_location();

-- 3. Orders.
alter table public.orders
  add column if not exists delivery_lat double precision,
  add column if not exists delivery_lng double precision;
grant select (delivery_lat, delivery_lng) on public.orders to authenticated;

create or replace function public.check_delivery_location()
returns trigger
language plpgsql security definer set search_path = ''
as $$
declare
  town text := (select name from public.service_area where id = 1);
begin
  -- place_order_in_area, below, leaves the place here for this order.
  new.delivery_lat := coalesce(
    nullif(current_setting('directbite.delivery_lat', true), '')::double precision, new.delivery_lat);
  new.delivery_lng := coalesce(
    nullif(current_setting('directbite.delivery_lng', true), '')::double precision, new.delivery_lng);
  if new.delivery_lat is null or new.delivery_lng is null then
    raise exception 'Mark your address on the map first. If you cannot, update the app.'
      using errcode = 'P0001';
  end if;
  if not public.in_service_area(new.delivery_lat, new.delivery_lng) then
    raise exception 'We only deliver inside %.', town using errcode = 'P0001';
  end if;
  return new;
end;
$$;

drop trigger if exists check_delivery_location on public.orders;
create trigger check_delivery_location
  before insert on public.orders
  for each row execute function public.check_delivery_location();

-- The existing place_order, plus the place on the map. All its own checks
-- (prices, stock, coupons) still run.
create or replace function public.place_order_in_area(
  p_lat double precision,
  p_lng double precision,
  p_restaurant_id text,
  p_reference text,
  p_customer_name text,
  p_customer_phone text,
  p_payment_method text,
  p_delivery_address text,
  p_coupon_code text,
  p_subtotal integer,
  p_discount integer,
  p_delivery_fee integer,
  p_tax integer,
  p_service_fee integer,
  p_total integer,
  p_items jsonb
)
returns jsonb
language plpgsql security invoker set search_path = ''
as $$
declare
  result jsonb;
begin
  perform set_config('directbite.delivery_lat', coalesce(p_lat::text, ''), true);
  perform set_config('directbite.delivery_lng', coalesce(p_lng::text, ''), true);
  -- Written out as text, so it fits whichever types place_order uses.
  execute format(
    'select to_jsonb(r) from public.place_order('
    'p_restaurant_id => %L, p_reference => %L, p_customer_name => %L, '
    'p_customer_phone => %L, p_payment_method => %L, p_delivery_address => %L, '
    'p_coupon_code => %L, p_subtotal => %L, p_discount => %L, p_delivery_fee => %L, '
    'p_tax => %L, p_service_fee => %L, p_total => %L, p_items => %L) r',
    p_restaurant_id, p_reference, p_customer_name, p_customer_phone, p_payment_method,
    p_delivery_address, p_coupon_code, p_subtotal, p_discount, p_delivery_fee,
    p_tax, p_service_fee, p_total, p_items
  ) into result;
  perform set_config('directbite.delivery_lat', '', true);
  perform set_config('directbite.delivery_lng', '', true);
  return result;
end;
$$;

revoke all on function public.place_order_in_area from public;
grant execute on function public.place_order_in_area to anon, authenticated;

commit;

-- The apps can use the new parts at once.
notify pgrst, 'reload schema';

-- Check the result: the town, and shops that still have no place on the map.
select name, lat, lng, radius_m from public.service_area;
select name, platform_status from public.restaurants where lat is null order by name;
