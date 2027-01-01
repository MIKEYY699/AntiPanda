-- Run in the Supabase SQL Editor.
-- Tells the owner when DirectBite approves, pauses or removes their restaurant.
-- Safe to run more than once.

create or replace function public.notify_owner_of_platform_status()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_reason text := coalesce(' Reason: ' || nullif(btrim(new.status_reason), ''), '');
  v_title text;
  v_message text;
begin
  if new.owner_id is null then
    return new;
  end if;

  if new.platform_status = 'active' and old.platform_status = 'pending' then
    v_title := 'Your restaurant is approved';
    v_message := 'Customers can now see ' || new.name || ' and order from it.';
  elsif new.platform_status = 'active' then
    v_title := 'Your restaurant is back';
    v_message := 'Customers can see ' || new.name || ' and order again.';
  elsif new.platform_status = 'paused' then
    v_title := 'Your restaurant is paused';
    v_message := 'Customers cannot see it or order for now.' || v_reason;
  elsif new.platform_status = 'cancelled' then
    v_title := 'Your restaurant was removed';
    v_message := 'DirectBite has removed it from the app.' || v_reason;
  else
    return new;
  end if;

  begin
    insert into public.notifications (user_id, title, message)
    values (new.owner_id, v_title, v_message);
  exception when others then
    -- A failed notification must never stop the approval itself.
    raise warning 'Could not notify the owner: %', sqlerrm;
  end;
  return new;
end;
$$;

revoke all on function public.notify_owner_of_platform_status() from public;

do $$
declare
  v_other text;
begin
  -- Two rules would send everything twice.
  select p.proname into v_other
  from pg_trigger t
  join pg_proc p on p.oid = t.tgfoid
  where t.tgrelid = 'public.restaurants'::regclass
    and not t.tgisinternal
    and t.tgenabled <> 'D'
    and p.proname <> 'notify_owner_of_platform_status'
    and p.prosrc ~* 'insert\s+into\s+(public\.)?notifications'
  limit 1;
  if v_other is not null then
    raise exception 'Nothing was changed: % already sends restaurant notifications.', v_other;
  end if;

  drop trigger if exists notify_owner_of_platform_status on public.restaurants;
  create trigger notify_owner_of_platform_status
    after update of platform_status on public.restaurants
    for each row
    when (old.platform_status is distinct from new.platform_status)
    execute function public.notify_owner_of_platform_status();
end;
$$;

select 'Owners are now told about approval, pause and removal.' as result;
