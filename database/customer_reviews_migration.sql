-- Run in the Supabase SQL Editor. Safe to run again.
-- Customers can only rate their own delivered orders, for the restaurant
-- that made them.
begin;

create table if not exists public.order_reviews (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null unique references public.orders(id) on delete cascade,
  customer_id uuid not null default auth.uid(),
  restaurant_id uuid not null,
  rating integer not null check (rating between 1 and 5),
  comment text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.order_reviews enable row level security;

drop policy if exists "Customers read their own order reviews" on public.order_reviews;
create policy "Customers read their own order reviews"
on public.order_reviews for select
using (customer_id = auth.uid());

drop policy if exists "Customers insert their own order reviews" on public.order_reviews;
create policy "Customers insert their own order reviews"
on public.order_reviews for insert
with check (
  customer_id = auth.uid()
  and exists (
    select 1
    from public.orders o
    where o.id = order_reviews.order_id
      and o.customer_id = auth.uid()
      and o.restaurant_id = order_reviews.restaurant_id
      and o.status = 'delivered'
  )
);

drop policy if exists "Customers update their own order reviews" on public.order_reviews;
create policy "Customers update their own order reviews"
on public.order_reviews for update
using (customer_id = auth.uid())
with check (
  customer_id = auth.uid()
  and exists (
    select 1
    from public.orders o
    where o.id = order_reviews.order_id
      and o.customer_id = auth.uid()
      and o.restaurant_id = order_reviews.restaurant_id
      and o.status = 'delivered'
  )
);

create or replace function public.submit_order_review(
  p_order_id uuid,
  p_rating integer,
  p_comment text default null
)
returns void
language plpgsql
security invoker
set search_path = public
as $$
declare
  v_restaurant_id uuid;
begin
  select restaurant_id
  into v_restaurant_id
  from public.orders
  where id = p_order_id
    and customer_id = auth.uid()
    and status = 'delivered';

  if v_restaurant_id is null then
    raise exception 'Only your own delivered orders can be rated';
  end if;

  if p_rating not between 1 and 5 then
    raise exception 'Rating must be between 1 and 5';
  end if;

  insert into public.order_reviews (
    order_id,
    customer_id,
    restaurant_id,
    rating,
    comment
  )
  values (
    p_order_id,
    auth.uid(),
    v_restaurant_id,
    p_rating,
    nullif(trim(coalesce(p_comment, '')), '')
  )
  on conflict (order_id) do update
  set rating = excluded.rating,
      comment = excluded.comment,
      updated_at = now();
end;
$$;

grant execute on function public.submit_order_review(uuid, integer, text) to authenticated;

create or replace function public.refresh_restaurant_review_rating()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_restaurant_id uuid;
begin
  v_restaurant_id := coalesce(NEW.restaurant_id, OLD.restaurant_id);
  update public.restaurants
  set
    rating = (
      select round(avg(r.rating)::numeric, 2)
      from public.order_reviews r
      where r.restaurant_id = v_restaurant_id
    ),
    review_count = (
      select count(*)
      from public.order_reviews r
      where r.restaurant_id = v_restaurant_id
    )
  where id = v_restaurant_id;
  return coalesce(NEW, OLD);
end;
$$;

drop trigger if exists order_reviews_refresh_rating on public.order_reviews;
create trigger order_reviews_refresh_rating
after insert or update or delete on public.order_reviews
for each row execute function public.refresh_restaurant_review_rating();

commit;

notify pgrst, 'reload schema';

-- Any rows below are ratings that break the new rule. Nothing is deleted.
select r.*
from public.order_reviews r
join public.orders o on o.id = r.order_id
where o.restaurant_id <> r.restaurant_id
   or o.status <> 'delivered'
   or o.customer_id is distinct from r.customer_id;
