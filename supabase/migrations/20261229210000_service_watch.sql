create extension if not exists pg_net;

alter table public.owner_alerts
  drop constraint owner_alerts_kind_known;

alter table public.owner_alerts
  add constraint owner_alerts_kind_known
  check (
    kind in ('nearly_used_up', 'used_up', 'daily_report', 'service_closed')
    or kind ~ '^papers_failing_([01][0-9]|2[0-3])$'
  );

select cron.schedule(
  'service-watch',
  '*/10 * * * *',
  $$
    select net.http_post(
      url := decrypted_secret || '/functions/v1/service-watch',
      timeout_milliseconds := 30000
    )
      from vault.decrypted_secrets
     where name = 'project_url'
  $$
);
