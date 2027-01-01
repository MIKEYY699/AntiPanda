-- Run in the Supabase SQL Editor. Safe to run again.
-- Customers can only rate their own delivered orders, for the restaurant
-- that made them. The last lines rehearse one rating and undo it again.
begin;

create table if not exists public.order_reviews (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null unique references public.orders(id) on delete cascade,
  customer_id uuid not null default auth.uid(),
  restaurant_id text not null,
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
      and auth.uid() in (o.customer_id, o.user_id)
      and o.restaurant_id::text = order_reviews.restaurant_id::text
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
      and auth.uid() in (o.customer_id, o.user_id)
      and o.restaurant_id::text = order_reviews.restaurant_id::text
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
  -- Restaurant IDs are text such as rest-002, not always a UUID.
  v_restaurant_id public.order_reviews.restaurant_id%type;
begin
  select restaurant_id
  into v_restaurant_id
  from public.orders
  where id = p_order_id
    and auth.uid() in (customer_id, user_id)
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
  v_restaurant_id public.order_reviews.restaurant_id%type;
begin
  v_restaurant_id := coalesce(NEW.restaurant_id, OLD.restaurant_id);
  update public.restaurants
  set
    rating = (
      select coalesce(round(avg(r.rating)::numeric, 2), 0)
      from public.order_reviews r
      where r.restaurant_id = v_restaurant_id
    ),
    review_count = (
      select count(*)
      from public.order_reviews r
      where r.restaurant_id = v_restaurant_id
    )
  where id::text = v_restaurant_id::text;
  return coalesce(NEW, OLD);
end;
$$;

drop trigger if exists order_reviews_refresh_rating on public.order_reviews;
create trigger order_reviews_refresh_rating
after insert or update or delete on public.order_reviews
for each row execute function public.refresh_restaurant_review_rating();

commit;

notify pgrst, 'reload schema';

-- Rehearsal: rate a delivered order as its own customer, look at the result,
-- then undo everything. Nothing is kept.
create temporary table if not exists rating_check (result text);
truncate rating_check;
do $$
declare
  v_order record;
  v_result text;
  v_count integer;
  v_stars integer;
begin
  select id, restaurant_id, coalesce(customer_id, user_id) as customer
  into v_order
  from public.orders
  where status = 'delivered' and coalesce(customer_id, user_id) is not null
  order by placed_at desc
  limit 1;
  if v_order.id is null then
    insert into rating_check values ('Ready, but there is no delivered order to rehearse with.');
    return;
  end if;
  begin
    perform set_config('request.jwt.claims',
      json_build_object('sub', v_order.customer, 'role', 'authenticated')::text, true);
    perform set_config('request.jwt.claim.sub', v_order.customer::text, true);
    set local role authenticated;
    perform public.submit_order_review(v_order.id, 4, null);
    select rating into v_stars from public.order_reviews where order_id = v_order.id;
    reset role;
    select review_count into v_count from public.restaurants
    where id::text = v_order.restaurant_id::text;
    if v_stars is distinct from 4 then
      raise exception 'The rating was saved, but the customer cannot see it.';
    elsif v_count is distinct from (select count(*)::integer from public.order_reviews
        where restaurant_id::text = v_order.restaurant_id::text) then
      raise exception 'The rating was saved, but the restaurant did not change.';
    end if;
    raise exception 'RATINGS WORK';
  exception when others then
    -- Going through here is what undoes the rehearsal.
    v_result := sqlerrm;
  end;
  insert into rating_check values (v_result);
end;
$$;
select result from rating_check;
