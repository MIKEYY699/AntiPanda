-- Run once in the Supabase SQL Editor. Safe to run again.
-- Fixes wrong wording and coupon limits stored in the database.
begin;

-- SMASH300 is advertised by Smash House Burgers as "One use per customer",
-- but worked at every restaurant with no limit.
update public.coupons
set restaurant_id = (select id from public.restaurants where slug = 'smash-house-burgers'),
    max_uses_per_customer = 1
where code = 'SMASH300'
  and exists (select 1 from public.restaurants where slug = 'smash-house-burgers');

-- WELCOME150 can be used once per customer, on any order, so say exactly that.
update public.coupons
set description = 'Rs 150 off one order above Rs 700. One use per customer.'
where code = 'WELCOME150';

update public.offers
set title = 'Rs 150 off one order',
    description = 'Use code WELCOME150 on orders above Rs 700. One use per customer.',
    expires_in = 'Once per customer'
where code = 'WELCOME150';

-- This list is shared by all restaurants, so it must not name one of them.
update public.payment_methods
set detail = 'Not available yet',
    unavailable_reason = 'JazzCash payments are not available yet'
where id = 'pay-wallet' and available = false;

-- The apps add the word "Opens" themselves.
update public.restaurants
set opens_at = regexp_replace(opens_at, '^\s*opens\s+', '', 'i')
where opens_at ~* '^\s*opens\s+';

commit;

-- Check the result:
select code, restaurant_id, max_uses_per_customer, description from public.coupons order by code;
select name, opens_at from public.restaurants where opens_at is not null;
