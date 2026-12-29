create table if not exists public.owner_alerts (
  alert_date date        not null,
  kind       text        not null,
  claimed_at timestamptz not null default now(),

  primary key (alert_date, kind),
  constraint owner_alerts_kind_known
    check (kind in ('nearly_used_up', 'used_up'))
);

comment on table public.owner_alerts is
  'One row for each alert sent to the owner on an Africa/Cairo day. The primary key is what keeps an alert to one a day. Service-role access only.';

alter table public.owner_alerts enable row level security;
alter table public.owner_alerts force row level security;

revoke all on public.owner_alerts from public, anon, authenticated, service_role;
grant select, insert, delete on public.owner_alerts to service_role;
