-- Mativio: email alert for every new website enquiry.
-- After each insert into public.enquiries, pg_net calls the notify-enquiry Edge Function with the new row.
-- The call carries a shared secret read from Supabase Vault ("enquiry_webhook_secret"); the same value is the
-- function's ENQUIRY_WEBHOOK_SECRET. No secret is stored in this file. If the Vault secret is missing, nothing is sent.
-- pg_net is asynchronous: a slow or failing email never blocks or rolls back the visitor's enquiry.

create extension if not exists pg_net with schema extensions;

create or replace function public.enquiries_notify()
returns trigger
language plpgsql
security definer
set search_path = public, extensions
as $$
declare
  secret text;
begin
  select decrypted_secret into secret from vault.decrypted_secrets where name = 'enquiry_webhook_secret' limit 1;
  if secret is null then
    return new;
  end if;
  perform net.http_post(
    url := 'https://ctzlfdfshdbhkydmwuss.supabase.co/functions/v1/notify-enquiry',
    headers := jsonb_build_object('Content-Type', 'application/json', 'x-webhook-secret', secret),
    body := jsonb_build_object('record', to_jsonb(new)),
    timeout_milliseconds := 5000
  );
  return new;
exception when others then
  -- never let an alert problem stop an enquiry from being saved
  return new;
end;
$$;
revoke all on function public.enquiries_notify() from public, anon, authenticated;

drop trigger if exists enquiries_notify on public.enquiries;
create trigger enquiries_notify after insert on public.enquiries
  for each row execute function public.enquiries_notify();
