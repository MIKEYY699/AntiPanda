-- Run in the Supabase SQL Editor to allow customers to cancel unaccepted orders.
alter table public.orders
  add column if not exists customer_id uuid
  references auth.users(id) on delete set null;

create or replace function public.set_order_customer_id()
returns trigger
language plpgsql
set search_path = public, pg_temp
as $$
begin
  if auth.uid() is not null then
    new.customer_id := auth.uid();
  end if;
  return new;
end;
$$;

drop trigger if exists orders_set_customer_id on public.orders;
create trigger orders_set_customer_id
before insert on public.orders
for each row
execute function public.set_order_customer_id();

create or replace function public.cancel_customer_order(p_order_id uuid)
returns void
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  update public.orders
  set status = 'cancelled'
  where id = p_order_id
    and customer_id = auth.uid()
    and status = 'placed';

  if not found then
    if exists (
      select 1
      from public.orders
      where id = p_order_id
        and customer_id is null
        and status = 'placed'
    ) then
      raise exception 'This order predates customer-linked cancellation. Contact the restaurant to cancel it.';
    end if;
    raise exception 'This order can no longer be cancelled. It may have already been accepted.';
  end if;
end;
$$;

revoke all on function public.cancel_customer_order(uuid) from public;
grant execute on function public.cancel_customer_order(uuid) to authenticated;

notify pgrst, 'reload schema';
