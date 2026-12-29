# F51 · A Telegram message to the owner when the day runs out

- **Status:** done, and tried on staging with real messages. Production waits for F44.
- **Branch:** `feature/owner-alert`, cut from `develop` at `a1d1db5`.
- **Asked by the owner:** 2026-12-29. He chose Telegram and these two messages.

## The messages

| When | Text |
|---|---|
| 80 % of `global_daily_call_cap` is used | ورقتي: اتشرح 400 ورقة من 500 النهارده. فاضل 100. |
| The first person refused because the day is over | ورقتي: الخدمة خلصت شغل النهارده الساعة 6:20 م، بعد 500 ورقة. السبب: … |

The cause is either our own cap, or the models having spent their day. In the second case the message says that raising the cap will not help.

## Tasks

- [x] **T01** The table `owner_alerts`. Its primary key (Cairo day and kind) is what keeps each message to one a day.
- [x] **T02** `_shared/alerts/`, called from the `explain-document` handler.
- [x] **T03** The real messages, from staging to the owner's phone.

## Notes

- **The person using the app never waits for it.** It runs after the answer (`EdgeRuntime.waitUntil`), and a failure is only a log line: `owner_alert.failed`.
- A message that Telegram refused gives its row back, so the next paper or refusal tries again.
- Only counts and the time are sent. Nothing from a paper, and nothing about a person.
- The bot token is part of Telegram's URL, so a network error is never logged or passed on.
- Without both `TELEGRAM_BOT_TOKEN` and `TELEGRAM_CHAT_ID` the alerts are off, and the worker logs `owner_alert.not_configured`.
- **Only production keeps the two secrets.** They are removed from staging after T03, so a test there is never taken for the real thing.
- Only `explain-document` alerts. The published 1.0.x shares our cap through `analyze-document`, so its papers count, but its refusals send nothing.
- The first message follows our cap only. Nothing warns before the models themselves run out, because they do not say how much is left.
- **For F44:** apply the migration to production, set the two secrets, then deploy `explain-document`.

## Checked on staging (2026-12-29)

- **Both messages were sent for real.** With the cap set to 3, the third paper sent the first message, and the next refusal sent the second. One more refusal sent nothing. Telegram accepted both. The two secrets were then removed from staging.
- `anon` and `authenticated` can do nothing with `owner_alerts`.
- A paper was explained in 8.2 s with the new function. With the cap lowered to the day's count, the next one was refused with 429, was not counted, and held no slot. The cap was put back to 900.
