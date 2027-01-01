-- Run in the Supabase SQL Editor. Makes a NEW secret every time it is run.
-- The secret is kept in Supabase Vault instead of in the code. Afterwards copy
-- it into Edge Functions > Secrets > WEBHOOK_SECRET; alerts stop until you do.
begin;

do $$
declare
  v_id uuid := (select id from vault.secrets where name = 'send_push_secret');
  v_new text := replace(gen_random_uuid()::text || gen_random_uuid()::text, '-', '');
begin
  if v_id is null then
    perform vault.create_secret(v_new, 'send_push_secret', 'Same value as WEBHOOK_SECRET in Edge Functions');
  else
    perform vault.update_secret(v_id, v_new);
  end if;
end;
$$;

create or replace function public.send_push_on_notification()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform net.http_post(
    url := 'https://rezyevmcohwhvxehrhla.supabase.co/functions/v1/send-push',
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'x-webhook-secret', (select decrypted_secret from vault.decrypted_secrets
                           where name = 'send_push_secret')),
    body := jsonb_build_object('record', to_jsonb(new))
  );
  return new;
exception when others then
  -- A failed alert must never stop the order itself.
  raise warning 'push failed: %', sqlerrm;
  return new;
end;
$$;

revoke all on function public.send_push_on_notification() from public, anon, authenticated;

commit;

select 'Done. Now copy send_push_secret from the Vault into WEBHOOK_SECRET.' as result;
