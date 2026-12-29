# Operations

How to run War2aty's backend day to day: the switches you can throw, the quotas
you have to watch, the pause that can take the service down on its own, and what
to do when something breaks.

Written for whoever is on the hook when the app stops working. It assumes the
Supabase dashboard and nothing else — no local checkout, no CLI.

Produced by F27-T09. Companion documents: `docs/RELEASE.md` for shipping
(F27-T25), `supabase/README.md` for the backend's internals.

---

## 0. The two projects

| | Production | Staging |
|---|---|---|
| Project ref | `ivbpmzasxpphclundjyy` | `jecujrsvbmashkpobtsz` |
| Region | `eu-central-1` (Frankfurt) | `ap-northeast-2` (Seoul) |
| What points at it | the released app | nothing, by default |

**Check the project name before you touch anything.** Staging is still called
`war2aty` while production is `war2aty-prod`; picking the wrong one from the
dashboard's project list has already cost one wasted round trip. Production is
the Frankfurt one.

Both run identical schema and identical function code. They do **not** share a
database, users, quotas or counters.

---

## 1. The kill switches

Everything in this section lives in one table, `public.app_runtime_config`, and
**takes effect on the very next request**. There is no cache to wait out and
nothing to redeploy: every function reads this table fresh on each call.

### What each switch does

| Key | Set it to | Effect | If the value is missing or broken |
|---|---|---|---|
| `analysis_enabled` | `false` | **The master switch.** `analyze-document` *and* `ocr-document` both answer `503 ANALYSIS_DISABLED`, and the app explains that the service is off rather than failing oddly | falls back to **on** |
| `global_daily_call_cap` | a number | Total analyses allowed per Cairo day across all users. Over it, callers get `GLOBAL_CAPACITY_REACHED` | **fails OPEN — unlimited.** A typo here silently removes the cap |
| `online_ocr_enabled` | `true` / `false` | Whether photos may be read online. `false` sends every capture down the on-device route, and any `ocr-document` call that still arrives gets `OCR_UNAVAILABLE` | **off** (opt-in by design) |
| `daily_limit` | a number | Analyses per user per Cairo day | **fails CLOSED** — a broken value stops that user, it does not free them |
| `minimum_app_version` | a version | Clients below it get `400 UNSUPPORTED_APP_VERSION`; from 1.1.0 on they open on the update page instead of the app (F52). Read `docs/RELEASE.md` §5 before touching it | — |
| `max_ocr_characters` | a number | Upper bound on OCR text accepted for analysis | — |
| `max_image_bytes` | a number | Upper bound on a decoded image payload | — |
| `schema_version` | — | The request contract the server speaks. **Do not change this by hand**; it moves with an app release | — |

The two opposite fail directions are deliberate. `daily_limit` is a product
rule, so an unreadable value must not hand out free analyses.
`global_daily_call_cap` is a safety valve, so an unreadable value must not lock
every user out of a working service. The price of that choice is that **the cap
is the one switch whose failure is invisible** — see §4.6.

### `maintenance_message` does nothing — do not rely on it

The table has a `maintenance_message` row. **It is not wired up.** `get-usage`
does not return it, and while the app parses it into a model, nothing displays
it. Setting it posts no notice to anybody.

To take the service down with an explanation the user actually sees, use
`analysis_enabled = false`.

### Throwing a switch

Dashboard → **SQL Editor** → run, then confirm:

```sql
-- turn the service off
update public.app_runtime_config set value = 'false'::jsonb
 where key = 'analysis_enabled';

-- raise the day's ceiling to 800
update public.app_runtime_config set value = '800'::jsonb
 where key = 'global_daily_call_cap';

-- read everything back, most recent change first
select key, value, updated_at
  from public.app_runtime_config
 order by updated_at desc;
```

Values are JSONB, so quote and cast: `'false'::jsonb`, `'800'::jsonb`, and
`'"1.0.1"'::jsonb` for a string. Afterwards make one real request from the app
and confirm the behaviour changed — the table saying the right thing is not the
same as the service doing it.

---

## 2. Watching the quotas

Every analysis spends one call on an analysis provider and — only when
`online_ocr_enabled` is on — one on the reader. All users share one set of keys,
so these are service-wide budgets, not per-user ones. **No upstream service is
ever paid for**, which makes these ceilings hard.

### Look at our own counter first

It is free, instant, and the only one denominated in Cairo days:

```sql
-- the day's analyses: reserved = in flight, successful = finished and counted
select usage_date, successful_count, reserved_count
  from public.global_analysis_usage_daily
 order by usage_date desc limit 14;

-- what has been failing, and why, over the last day
select error_code, count(*)
  from public.analysis_attempts
 where created_at > now() - interval '1 day'
   and status = 'failed'
 group by error_code
 order by 2 desc;
```

A day climbing toward `global_daily_call_cap` is the most useful early warning
you have. A `reserved_count` that grows without becoming `successful_count`
means requests are starting and not finishing.

### What is breaking in the app (F27-T12)

The app reports its own failures to `public.error_reports`: a closed error code,
which stage it happened in, the app version, and the request id of the call that
failed. **No stack traces, no messages, no document content** — the table has no
column that could hold any (§7). So it tells you *that* something is broken and
roughly where, never what was on the page.

What is breaking, right now:

```sql
select error_code, count(*) as n, max(reported_at) as last_seen
  from public.error_reports
 where reported_at > now() - interval '24 hours'
 group by error_code
 order by n desc;
```

Reading the result:

- **A code that was always there** is usually not a defect. `CAMERA_PERMISSION`,
  `NO_INTERNET` and `DAILY_LIMIT_REACHED` are users meeting the app's own rules.
- **`UNCAUGHT_FLUTTER_ERROR` / `UNCAUGHT_PLATFORM_ERROR` are different.** These
  are crashes — code that did something nobody expected. A sudden appearance
  after a release is the strongest signal in this table, and the response is
  §4.7.
- **A spike in one code after a release** names the stage to look at; break it
  down by `app_version` to confirm the release is the cause:

```sql
select app_version, error_code, count(*)
  from public.error_reports
 where reported_at > now() - interval '48 hours'
 group by app_version, error_code
 order by 3 desc;
```

- **`request_id` ties a report to the server's own log line** for the same call.
  Copy it into the function logs' search box to see our side of the failure.

Two limits to know before you trust a count:

- **The app sends at most 20 reports per run**, and stops reporting for the rest
  of that session. A crash loop shows up as *a few* rows, not thousands.
- **The server stops at 100 rows per user per day** and silently drops the rest,
  so a single broken install cannot drown out everyone else's reports — or the
  free tier.

Rows are kept **90 days** and swept nightly (§3). Nothing can edit a row once
written: the table has no `UPDATE` grant at all, not even for the service role.

### The upstream ceilings

Limits as read on **2026-12-28**. They move — re-check before relying on a
number, and never raise our cap on the strength of this table alone.

| Provider | Role | Free ceiling | Resets | Where to look |
|---|---|---|---|---|
| **Gemini** 3.5 Flash-Lite | reads the photo, explains first | **500 req/day** shared by both jobs, 15 req/min | midnight Pacific, 10:00 in Cairo | AI Studio → Rate limit |
| **Gemini** 3.1 Flash-Lite | reads when 3.5 cannot | 500 req/day, 15 req/min | as above | AI Studio → Rate limit |
| **Groq** `openai/gpt-oss-120b` | explains second | **100 req/day**, 10 req/min, 8,000 tokens/min | rolling | console.groq.com → Limits |
| **Cloudflare** `@cf/google/gemma-4-26b-a4b-it` | explains third | 10,000 neurons/day, about 21 an explanation | 00:00 UTC, 02:00 or 03:00 in Cairo | dash.cloudflare.com → Workers AI |
| **Supabase** | everything | 500,000 function calls/month, 500 MB database | monthly | Dashboard → Reports → Usage |

What that table does not say out loud:

- **A paper costs two calls**, one to read and one to explain. Gemini alone ends
  near 250 papers. With 3.1 reading and the other two explaining, the day can
  reach about 750. Those are estimates from F48, not a promise.
- **Reading has only Gemini behind it.** If both Flash-Lite models are out,
  nothing works, whatever Groq and Cloudflare have left.
- **The published 1.0.x** uses `ocr-document` and `analyze-document`, which spend
  the same Gemini and Groq quotas when the keys are shared. `analyze-document`
  has Groq alone: Mistral, its fallback, stopped being free in November 2026.
- **Free plans shrink without notice.** Groq went from 1,000 requests a day to 100
  in December 2026. Look at who answers once a week:

```
event = "explain.write"   → provider, failed_over, primary_failure
event = "explain.read"    → the same, for the photo
```

  `primary_failure` = `bad_request` means a model id was retired or mistyped. The
  next model is carrying the load; fix the id in the project's secrets
  (`GEMINI_EXPLAIN_MODEL`, `GEMINI_OCR_MODELS`, `CLOUDFLARE_EXPLAIN_MODEL`).

### Database size

```sql
select pg_size_pretty(pg_database_size(current_database()));
```

11 MB as of 2026-10-06 against a 500 MB ceiling. Our own tables are a rounding
error; the growth comes from `auth` — one row per install plus its sessions and
refresh tokens. The nightly purges (§3) are what hold that down.

**One thing the purges do not reach:** `auth.refresh_tokens` for a user who keeps
coming back. Rotation writes a row per refresh, and the idle-user purge never
touches an active user.

```sql
select count(*) from auth.refresh_tokens;
```

If that climbs out of proportion to your user count, a revoked-token sweep is
cheap to add.

---

## 3. The inactivity pause, and why it is dangerous here

A free Supabase project **pauses after about 7 days of insufficient activity.**
API requests, database queries and function invocations all count. **Browsing
the dashboard does not.**

Why this is worse than it sounds: **pg_cron runs inside the database, so a
paused project stops the retention jobs — and they do not come back on their own
when you unpause.** A project that paused and was restored is a project whose
nightly purges are silently dead until someone re-applies them.

Once the app is live, production's own traffic keeps it awake. The exposure is
**before launch, and staging always** — staging has no users at all.

```sql
-- any real traffic in the last week?
select max(created_at) from public.analysis_attempts;

-- are the jobs still there and running?
select jobname, schedule, active from cron.job where jobname like 'purge-%';
```

All three jobs should read `active = true`: `purge-old-analysis-attempts` at
`30 1 * * *`, `purge-idle-anonymous-users` at `0 2 * * *`, and
`purge-old-error-reports` at `30 2 * * *` (F27-T12). Those are UTC, so 03:30,
04:00 and 04:30 in Cairo, an hour later in summer.

### Keeping a project awake for nothing

One request a day is enough, and `health` needs no credentials. GitHub Actions
is free on this public repository, so this costs nothing:

```yaml
# .github/workflows/keep-alive.yml — not committed; add it if a pause bites
name: Keep alive
on:
  schedule: [{ cron: "17 5 * * *" }]
  workflow_dispatch:
permissions: {}
jobs:
  ping:
    runs-on: ubuntu-latest
    steps:
      - run: |
          for ref in ivbpmzasxpphclundjyy jecujrsvbmashkpobtsz; do
            curl -fsS "https://$ref.supabase.co/functions/v1/health" && echo " <- $ref"
          done
```

Two caveats if you add it. A scheduled workflow is disabled automatically after
60 days without repository activity, so it is not maintenance-free. And a ping
keeps the project *awake*; it does nothing about the storage and invocation
ceilings in §2.

**If a project has already paused:** restore it from the dashboard, then
immediately re-check `cron.job`. If the purges are gone, re-apply
`supabase/migrations/20261006100000_data_retention_jobs.sql` **and**
`supabase/migrations/20261006150000_error_reports.sql` from the SQL Editor —
the third job lives in the second file.

---

## 4. Incidents

Telegram tells you about trouble (F51, F44), in both the published versions:

| Message | When |
|---|---|
| Papers are failing | 3 or more in the last hour, at most one message an hour |
| The daily report | after 21:00 in Cairo, for the last 24 hours, even when nothing happened |
| The service is closed | `analysis_enabled` or `explain_enabled` is off, once a day |
| The day is nearly used up, or used up | §4.4, from the new version only |

The first three come from the `service-watch` function, which `pg_cron` calls
every 10 minutes. **No report by 21:15 means the watcher itself is down**: look
at `cron.job`, at the `project_url` row in the Vault, and at the two
`TELEGRAM_*` secrets. If Supabase is down, nothing can be sent.

Only counts, causes, versions and times are sent, never anything from a paper.

For each case: how it reaches you, what to check, what to do, and how to know it
is over.

### 4.1 "The app says analyses are unavailable"

Users see the service-disabled copy. That is `ANALYSIS_DISABLED`, which comes
from exactly one place:

```sql
select value from public.app_runtime_config where key = 'analysis_enabled';
```

`false` means somebody — possibly you, during an earlier incident — left the
master switch off. Set it back to `true`. If it is already `true`, the app is
working from a config it cached before it lost connectivity, and that clears
itself.

### 4.2 Analyses fail for everyone and the switch is on

Find out what the failures are called:

```sql
select error_code, count(*) from public.analysis_attempts
 where created_at > now() - interval '2 hours' and status = 'failed'
 group by error_code order by 2 desc;
```

| Mostly | Means | Do |
|---|---|---|
| `AI_RATE_LIMITED` | a provider is throttling or out of quota | §4.3 |
| `GLOBAL_CAPACITY_REACHED` | the day's cap is spent | §4.4 |
| `TIMEOUT` | providers are slow, not refusing | nothing at first; if it persists, raise `AI_TIMEOUT_SECONDS` in the project's secrets — but it must stay **below** the app's own 30 s timeout, or the app abandons analyses that still cost the user a slot |
| `ANALYSIS_FAILED` | the model answered with unusable output | usually a poor scan; a sudden spike suggests a provider changed a model under us |
| `INTERNAL_ERROR` | our bug | read the function logs in the dashboard |

### 4.3 A provider is out of quota

Confirm against the consoles in §2. The order is **Gemini, Groq, Cloudflare** for
explaining, and **Gemini 3.5, Gemini 3.1** for reading.

- **One explaining provider out:** nothing to do. The next one answers.
- **Cloudflare out as well as Groq:** only about 250 papers a day are left. Lower
  `global_daily_call_cap` to `250` so the day ends predictably.
- **Both Gemini Flash-Lite models out:** no photo can be read. Set
  `analysis_enabled = false` until they return. A clear "service is off" beats a
  stream of failures.

### 4.4 The day's cap is spent

Telegram tells you at 80 % of the cap, and again when the first person is
refused, once each a day (`owner_alerts`, F51). No message at all on a day that
ran out means `owner_alert.failed` or `owner_alert.not_configured` in the log.

`GLOBAL_CAPACITY_REACHED` has two causes. If the log has
`explain.global_capacity_reached`, it is our own cap, below. If it has
`explain.read` or `explain.write` with `failure: daily_quota_spent`, the models
themselves are used up for the day, and raising the cap cannot help.

```sql
select * from public.global_analysis_usage_daily order by usage_date desc limit 3;
```

`successful_count` sitting at the cap on an ordinary day means the cap is too low
for real demand — raise it, having first checked §2 that the providers can carry
the new number. At the cap by mid-morning is more likely abuse than success: §4.6.

The cap resets at Cairo midnight, not UTC midnight.

### 4.5 The project paused

See §3. Restore, then **check `cron.job`**.

### 4.6 Suspected abuse

The uncomfortable part, written down so it is not a discovery mid-incident: the
repository is public, so the production URL and publishable key are public;
anonymous sign-in is on and needs no human; and a reinstall resets the per-user
limit. `global_daily_call_cap` bounds the damage to one day's planned traffic —
and **it does not cover `ocr-document`**, because reading a photo takes no quota
slot. With `online_ocr_enabled` on, a script can exhaust Gemini's 500/day
without ever touching the analysis cap.

What you can see:

```sql
-- one install hammering, or many installs behind one pattern
select installation_hash, count(*), min(created_at), max(created_at)
  from public.analysis_attempts
 where created_at > now() - interval '1 day'
 group by installation_hash order by 2 desc limit 20;
```

What you can do, in order of how little it costs real users:

1. `online_ocr_enabled = false` — removes the unprotected surface entirely and
   leaves the app fully working on-device.
2. Lower `global_daily_call_cap` to just above honest demand.
3. Lower `daily_limit` from 3.
4. Tighten anonymous sign-ins (Dashboard → Authentication → Rate Limits; the
   default is 30/hour/IP). **Last resort, and know the cost:** Egyptian mobile
   users share carrier-NAT addresses, so a tight per-IP limit locks out real
   people while barely inconveniencing an abuser with a pool of addresses.
5. `analysis_enabled = false`, if it is bad enough to warrant stopping.

The durable fix is app attestation, which is deferred — so until then these five
levers are what exists.

### 4.7 A release is broken

**First, confirm it from the app's own reports** (§2), which is the only place a
client-side break is visible at all:

```sql
select app_version, error_code, count(*)
  from public.error_reports
 where reported_at > now() - interval '24 hours'
 group by app_version, error_code
 order by 3 desc;
```

A code that appears only under the new `app_version` — and especially an
`UNCAUGHT_*` one — is the release, not the backend.

Raise `minimum_app_version` to the first good version. Clients below it get
`400 UNSUPPORTED_APP_VERSION` and tell the user to update, instead of failing in
whatever way the bug produces. It is a blunt instrument: it locks out everyone
who cannot update yet. See `docs/RELEASE.md`.

---

## 5. What this document cannot do yet

- **No alerting on errors.** The error table exists (F27-T12, in §2) but nothing
  watches it: you still have to look. A nightly query that mails you yesterday's top
  codes is the cheap next step, and needs no new infrastructure.
- **No backups on the free plan.** There is no point-in-time restore. What is in
  the database is all there is — survivable only because every document lives on
  the user's own phone and the server holds nothing but counters and anonymous
  identities. Treat that as a standing reason never to put anything else here.
- **The retention jobs have never run for real.** Their first meaningful sweep is
  90 days away for attempts and 12 months for idle users. They are proven by
  tests, not yet by a live sweep.
