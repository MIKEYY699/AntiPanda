-- Run in the Supabase SQL Editor. Safe to run again.
-- Each restaurant sets its own GST in the Owner app. Until it does, it stays
-- at 16%. Orders are then checked against that restaurant's own GST.
begin;

alter table public.restaurants
  add column if not exists tax_percent integer not null default 16
  check (tax_percent between 0 and 30);
grant select (tax_percent) on public.restaurants to anon, authenticated;
grant insert (tax_percent), update (tax_percent) on public.restaurants to authenticated;

-- Changes only the two places in place_order that use the fixed 16%. All its
-- other checks stay as they are. Stops without changes if they are not found.
do $$
declare
  v_code text := pg_get_functiondef((
    select oid from pg_proc
    where pronamespace = 'public'::regnamespace and proname = 'place_order'
  ));
  v_old_rate constant text := 'c_tax_rate   constant numeric := 0.16;   -- must match the apps';
  v_old_tax constant text := '(v_subtotal - v_discount) * c_tax_rate)';
begin
  if position('v_rest.tax_percent' in v_code) > 0 then
    return; -- already done
  end if;
  if (length(v_code) - length(replace(v_code, 'c_tax_rate', ''))) / length('c_tax_rate') <> 2
     or position(v_old_rate in v_code) = 0
     or position(v_old_tax in v_code) = 0 then
    raise exception 'Nothing was changed: place_order is different from what was expected.';
  end if;
  v_code := replace(v_code, v_old_rate, '-- GST comes from restaurants.tax_percent');
  v_code := replace(v_code, v_old_tax, '(v_subtotal - v_discount) * v_rest.tax_percent / 100.0)');
  execute v_code;
end;
$$;

commit;

notify pgrst, 'reload schema';

-- Check the result: the GST of every restaurant.
select name, tax_percent from public.restaurants order by name;
