-- Run in the Supabase SQL Editor to enable permanent account deletion.
-- Deletes account-linked records and removes the user's auth identity.

create or replace function public.delete_my_account()
returns void
language plpgsql
security definer
set search_path = auth, public, pg_temp
as $$
declare
  v_user_id uuid := auth.uid();
  v_table text;
  v_owner_column text;
  v_order_ids uuid[];
begin
  if v_user_id is null then
    raise exception 'You must be signed in to delete your account.';
  end if;

  -- Delete known account-owned records.
  foreach v_table in array array[
    'profiles',
    'addresses',
    'customer_addresses',
    'notifications',
    'device_tokens',
    'push_tokens',
    'order_reviews',
    'carts'
  ] loop
    if to_regclass('public.' || v_table) is not null then
      if exists (
        select 1
        from information_schema.columns
        where table_schema = 'public'
          and table_name = v_table
          and column_name = 'customer_id'
      ) then
        v_owner_column := 'customer_id';
      elsif exists (
        select 1
        from information_schema.columns
        where table_schema = 'public'
          and table_name = v_table
          and column_name = 'user_id'
      ) then
        v_owner_column := 'user_id';
      elsif v_table = 'profiles' and exists (
        select 1
        from information_schema.columns
        where table_schema = 'public'
          and table_name = 'profiles'
          and column_name = 'id'
      ) then
        v_owner_column := 'id';
      else
        v_owner_column := null;
      end if;

      if v_owner_column is not null then
        execute format(
          'delete from public.%I where %I = $1',
          v_table,
          v_owner_column
        ) using v_user_id;
      end if;
    end if;
  end loop;

  -- Preserve restaurant order history, but detach and redact customer PII.
  if to_regclass('public.orders') is not null then
    if exists (
      select 1
      from information_schema.columns
      where table_schema = 'public'
        and table_name = 'orders'
        and column_name = 'customer_id'
    ) then
      select coalesce(array_agg(id), array[]::uuid[])
      into v_order_ids
      from public.orders
      where customer_id = v_user_id;

      if exists (
        select 1
        from information_schema.columns
        where table_schema = 'public'
          and table_name = 'orders'
          and column_name = 'customer_name'
      ) then
        execute 'update public.orders set customer_name = ''Deleted customer'', customer_id = null where customer_id = $1'
        using v_user_id;
      else
        execute 'update public.orders set customer_id = null where customer_id = $1'
        using v_user_id;
      end if;

      -- Redact optional PII columns when they exist.
      if exists (
        select 1
        from information_schema.columns
        where table_schema = 'public'
          and table_name = 'orders'
          and column_name = 'customer_phone'
      ) then
        execute 'update public.orders set customer_phone = null where id = any($1)'
        using v_order_ids;
      end if;
      if exists (
        select 1
        from information_schema.columns
        where table_schema = 'public'
          and table_name = 'orders'
          and column_name = 'delivery_address'
      ) then
        execute 'update public.orders set delivery_address = ''Deleted'' where id = any($1)'
        using v_order_ids;
      end if;
      -- Notes typed on dishes can contain personal details too.
      if exists (
        select 1
        from information_schema.columns
        where table_schema = 'public'
          and table_name = 'order_items'
          and column_name = 'instructions'
      ) then
        execute 'update public.order_items set instructions = '''' where order_id = any($1)'
        using v_order_ids;
      end if;
    end if;
  end if;

  delete from auth.identities where user_id = v_user_id;
  delete from auth.users where id = v_user_id;
end;
$$;

revoke all on function public.delete_my_account() from public;
grant execute on function public.delete_my_account() to authenticated;

notify pgrst, 'reload schema';
