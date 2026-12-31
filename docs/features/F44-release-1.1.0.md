# F44 · Release 1.1.0

- **Status:** plan written 2026-12-29, agreed by the owner the same day. The code (A), the words (B) and the production server (D) are done, except what is still open in T09 and T10. The build (E) is made and checked. Next is internal testing (F).
- **Branch:** `release/1.1.0`, cut from `develop` (bde84f0).
- **Ships as:** `1.1.0+5` (build 4 was only on internal testing). The last build on Play is `1.0.2+3`.
- **Depends on:** F35 to F52, all merged.

## Decided by the owner (2026-12-29)

- The swapped day and month (10/1/2027 read as 1 October) is fixed **before** the release.
- Making the app smaller (F42-T33) comes **after** it.
- `functionRegion` is fixed **before** it. The audio player test that sometimes fails can wait.
- Production is not touched without his yes, step by step.
- **4 papers a day for each person** in the new version, not 5. 1.0.x keeps its 3.
- **1.0.x must keep working for the people who have it.** One paper is explained on 1.0.2 after every step on production.
- **He is told on Telegram when papers fail**, in both versions: an alert, a daily report, and a word when the service is switched off.

## What production has today (read on 2026-12-29, nothing changed)

| | Production | Needed for 1.1.0 |
|---|---|---|
| `explain-document`, `speech-tokens` | not there | deploy both |
| `get-usage` | old: sends no explain fields and no minimum version | deploy |
| `report-error` | old: refuses the codes `VOICE_SERVICE` and `AUDIO_PLAYBACK` | deploy |
| `ocr-document`, `analyze-document`, `health` | what 1.0.x uses | leave alone, except T06 in `analyze-document` |
| Migrations | 12 recorded, up to `20261010120000` | 3 more, `20261108120000`, `20261109120000`, `20261229120000`, and what T04 and T05 add |
| `explain_enabled` | `false` | `true`, as the last step |
| `explain_daily_limit` | no row | 4, from the migrations |
| `global_daily_call_cap` | 500 | stays 500 |
| `minimum_app_version` | `1.0.0` | stays `1.0.0` |
| Secrets missing | `GEMINI_EXPLAIN_MODEL`, three `CLOUDFLARE_*`, two `TELEGRAM_*` | set |
| `GEMINI_OCR_MODELS` | set, but not the value staging was tested with | set to staging's value |

- The two rows of `20261108120000` were added by hand in November without being recorded. Running it again changes nothing.
- **Use:** 2 to 8 papers a day, 43 people active in the last 7 days, 331 anonymous users.
- **1.0.x fails often:** in the last ten days 37 papers were explained and 8 ended with an error code, 3 of them today. Those 3 were one person trying the same way within 14 seconds: the model had answered, and our own code refused the answer (T06). The logs of the other 5 are gone.
- **Region:** of the last day's 74 calls, 9 ran in Frankfurt beside the database. 43 ran in Zurich and 20 in Mumbai.
- **Error reports carry no app version.** Not one row has it: the app never fills the field. After the release we could not tell a 1.1.0 error from a 1.0.x one.
- Staging runs the same `explain-document` and `get-usage` code as `develop`. `speech-tokens` could not be downloaded to compare; its code has not changed since it was deployed there on 17 December.
- Production and staging share the same Gemini and Groq keys, so tests on staging spend the users' quota.

## Tasks

### A. Fixes in the code

- [x] **T01** Day and month. A date in numbers is read day first. When the model turns it round, it is corrected from the paper before anything else is checked: the date itself, and the same date inside every text the voice reads. The prompt says the rule too.
  - Left alone when the paper prints both dates, names the month beside the day, writes the year first, or writes its other dates month first (9/25/2027).
- [x] **T02** `bootstrap.dart` passes `functionRegion` on, with a test on the environment the app really starts with.
- [x] **T03** Error reports carry the app version.
  - Found on the way: the server refused every report about the explaining stage, because the name `explain` was never added to its list (F38). 1.1.0 would have failed in silence. Development builds do not send reports, so nothing had shown it. A test now compares the two lists.
- [x] **T04** 4 papers a day: a migration for `explain_daily_limit`, and the same number as the server's default. A project somebody has set by hand (staging has 100) is left as it is.
- [x] **T05** Telegram, for both versions. A function of its own, `service-watch`, called by the database every 10 minutes, reads the tables both versions already write to, so the old functions are not touched:
  - a failure alert when 3 papers fail within an hour, at most one an hour: how many, from how many people, when, why, and in which version;
  - a daily report after 9 in the evening for the last 24 hours, sent even when nothing happened, so its absence is a sign too;
  - once a day while the service is closed. It does not wait for somebody to try, because the new app stops at its own gate and the server never hears of it.
  - Each project needs its own address in the Vault (`project_url`) or the schedule calls nothing. Docker was off when they were written, so staging (T10) was their first run.
  - The function is open, like `health`: it takes nothing in and says only `ok`.
- [x] **T06** 1.0.x: a paper the model calls unreadable, with its texts empty, was answered as `ANALYSIS_FAILED`, so people saw "a problem, try again" and kept trying. It is now answered as unsupported, which 1.0.x already has a page for.
  - For production it is on `fix/unreadable-paper-1.0` (986ae3d7), cut from the commit that is deployed there today, byte for byte. **Deploy `analyze-document` from that branch, never from this one**, in a step of its own.

Checked on 2026-12-29: 2,749 app tests, the server's unit tests, analyze and format, all green.

### B. The words

- [x] **T07** The privacy text inside the app, rewritten once, and `CLAUDE.md` §7 with it. Offline reading is gone, the photo is saved with every paper, and the text goes to more than one service.
- [x] **T08** The published privacy policy and terms, Arabic and English, as version 1.1. To change: offline reading, saving the photo by choice, the consent switch, the two removed delete buttons, the lock-screen setting, and 3 papers a day.
- [x] **T09** The Play page: description, "what's new", new screenshots, and the Data safety form (the text of the paper changes from optional to required, because the switch that stopped it is gone).
  - The texts are in [F44-store-texts.md](F44-store-texts.md). Left: the screenshots.
  - **The owner wants the store screenshots changed and their design redone (2026-12-30)**, not only new pictures in the old design. Agree on the look with him before making anything. Needed before T21.
  - Done the same day: seven pictures, approved, in `store/screenshots/ar/`. The wide one stays as it was. His store starts from the right in Arabic and from the left in English, so there is a second set for the English listing, in `store/screenshots/en-US/`: the same Arabic words, laid out from the left.
- [x] The owner reads and approves every text before it goes anywhere (2026-12-29).
- **The policy is short on purpose.** He rejected a full draft: it holds what Google Play asks for and nothing more. `legal/` has the new pages; the public site still shows 1.0 until T21.
- The page he approved them from: https://claude.ai/artifact/VbmGcVBSmUVEC8Jd3qRRRJ .
- Two old promises are no longer true and go with this rewrite: "the app marks a value it is not sure of" (it now leaves it out and says so aloud), and "the paper is read on the phone without internet".

### C. Staging

- [ ] **T10** Staging, then the phone.
  - [x] **On staging (2026-12-29):** the three new migrations, `explain-document`, `get-usage`, `report-error`, `service-watch`, and `analyze-document` from `fix/unreadable-paper-1.0`. The schedule ran by itself at 17:00 and sent the failure alert, and closing `explain_enabled` for a moment sent the other one. A paper with 10/1/2027 came back as 10 January twice. A report about the explaining stage was stored with version 1.1.0. Two unreadable texts sent the way 1.0.2 sends them came back `unsupported` with empty texts: that is the bug of T06, seen for real, and fixed.
  - `anon` and `authenticated` can run no function in `public`, cannot read `owner_alerts`, and cannot reach `net` over the API.
  - [ ] The daily report, first due at 21:00 on 2026-12-29. It was sent on time. ~~Then remove the two `TELEGRAM_*` secrets from staging.~~ The owner wants staging's messages to keep coming too (2026-12-31): leave the secrets there.
  - [x] The owner got both messages and finds them clear.
  - [x] On the phone, with a new test build (installed 2026-12-29 17:08; the release key signs dev builds too, so a copy is signed with the debug key to go over the one on the phone): a paper with 10/1/2027, one ordinary paper, the voice, and a reminder. The owner walked it and it is fine (2026-12-29).

### D. Production, the server (each step after his yes)

After every step: `python -X utf8 supabase/tools/old_version_check/check.py config/prod.json`. It sends a made-up paper the way 1.0.2 does, and spends one read, one explanation and one anonymous user.

- [x] **T11** The migrations, on 2026-12-29 at 17:40 with the owner's yes: six files, the three old ones and the three of this feature.
  - `explain_enabled` is still off, `explain_daily_limit` is 4, and `daily_limit` and the cap are unchanged. Outsiders can run no function and cannot touch `owner_alerts`. The new schedule runs but calls nothing, because the project's address is not in the Vault yet.
  - A made-up paper sent the way 1.0.2 sends it was read (12.4 s, slow but near the 11.4 s seen the day before) and explained.
- [x] **T12** The secrets: `GEMINI_EXPLAIN_MODEL`, `GEMINI_OCR_MODELS`, `CLOUDFLARE_ACCOUNT_ID`, `CLOUDFLARE_API_TOKEN`, `CLOUDFLARE_EXPLAIN_MODEL`, `TELEGRAM_BOT_TOKEN`, `TELEGRAM_CHAT_ID`. And the project's address in the Vault, as `project_url`.
  - The values are in `supabase/.env`, the same ones staging was tested with. Send only these seven, never the whole file: the others there are not all production's.
  - Hold back `project_url` until T13 and T06's function are up. It is what starts the messages.
  - Done on 2026-12-29 at 17:46 with the owner's yes: the seven are set, each with the same fingerprint as on staging. No function running on production reads any of them yet: `ocr-document` there reads `GEMINI_MODEL`, which was not touched. `project_url` came later, in the last line here.
  - A made-up paper sent the way 1.0.2 sends it was read in 3.7 s and explained in 3.2 s.
  - `project_url` is in the Vault since 2026-12-30 at 02:10, with the owner's yes. The next run, at 02:20, answered 200 and claimed the closed-service message, which will come once a day until T15. A 1.0.2 paper sent right after the change was read (1.8 s) and explained (1.7 s). To stop the messages, delete that row from the Vault.
- [x] **T13** Deploy `explain-document`, `speech-tokens`, `get-usage`, `report-error` and `service-watch`, by name. Then `analyze-document` from its own branch (T06). Never "deploy all": that would replace the two functions 1.0.x lives on.
  - [x] On 2026-12-29 at 17:48, with the owner's yes: `explain-document`, `service-watch`, `get-usage` and `report-error`. The `get-usage` and `report-error` that were running were downloaded first and match `fix/groq-primary-analysis` file for file, so that branch is the way back.
    - After it, a made-up paper sent the way 1.0.2 sends it was read (2.1 s) and explained (2.1 s), the limit is still 3, and a report in the shape 1.0.2 sends was accepted. `explain-document` refuses with `ANALYSIS_DISABLED`. `service-watch` starts; it was not run, because it would send a message.
  - [x] `speech-tokens`, on 2026-12-30 with the owner's yes, bundled with Docker (script size 16 MB). The first try, the day before, was refused with 413, `request entity too large`. `--use-api` sends its files unpacked, and they are over the limit. It has to be bundled with Docker (no `--use-api`), as it was for staging: 16 MB of the 20 allowed. Nothing on production needs it before T15, so the owner put it off (2026-12-30); it goes up before `explain_enabled` is turned on.
  - [x] `analyze-document` from `fix/unreadable-paper-1.0`, on 2026-12-30 with the owner's yes. The one that was running differed from it by the two lines of the fix and nothing else, and matches `fix/groq-primary-analysis`, the way back.
    - After it, an ordinary paper sent the way 1.0.2 sends it was read (2.3 s) and explained (1.7 s), and two unreadable texts came back `unsupported` with empty texts instead of an error.
- [x] **T14** With `explain_enabled` still `false`: the new function refuses politely, and 1.0.2 still explains a paper.
  - On 2026-12-30: `explain-document` and `speech-tokens` both answered `ANALYSIS_DISABLED`, and 1.0.2 explained its paper (the reading took 10.4 s that time).
- [x] **T15** Turn `explain_enabled` on. Explain one made-up paper, hear its voice, and check the counter.
  - On 2026-12-30, with the owner's yes. A made-up paper sent the way 1.1.0 sends it was explained in 2.9 s, with 10/1/2027 as 10 January; `speech-tokens` answered for its five cards in 1.1 s; the counter went from 4 to 3. A 1.0.2 paper right after it was read (3.9 s) and explained (1.7 s), with its limit still 3.
  - The sound itself has not been heard against production. That is T19, on a phone.

**Way back:** `explain_enabled = false` stops the new flow at once. 1.0.x does not read it. The old `get-usage` and `report-error` sources are downloaded before T13 so they can be put back.

### E. The build

- [x] **T16** Version `1.1.0+4`, then format, analyze, all tests, and the server's tests.
  - On 2026-12-30: format and analyze clean (4 infos), 2,741 app tests and 1,445 server tests passed (83 server tests need a local stack and were skipped). The 8 app tests fewer than on 29 December went with the shorter legal texts (T07, T08).
  - Running three `flutter test` groups at once just after `pubspec.yaml` changes breaks `build/unit_test_assets`: every test that taps a button fails on `ink_sparkle.frag`. Run one small test first, then the groups.
- [ ] **T17** The bundle and the APK, the Play compliance check on both, the signature, and a copy of the symbols off this machine. The production APK of 26 December passed the same check at 53.9 MB.
  - [x] On 2026-12-30, from f2018e68, in `build/release-1.1.0+4/`: the bundle (134.9 MB, about 50 MB of it for one arm64 phone) and an APK with every ABI (175.2 MB). Both passed the compliance check, are version 1.1.0 build 4, are signed with the release key (`8B:72:40:7C:…:79:14:03`, the one of F27), and hold the production address and not staging's. The two builds made the same symbols.
  - [x] **Build 5**, on 2026-12-30, from e6efd88f, in `build/release-1.1.0+5/`, with the owner's yes. It fixes two faults of the paper page seen while taking the store pictures: the parts of the progress bar not read yet were invisible, and the month strip did not fill the date badge. 2,743 app tests passed, and the bundle and the APK passed the same checks as build 4. The APK's first packaging failed with the machine short of memory; the second try passed.
  - [x] The owner uploaded build 5 to internal testing and tried it (2026-12-31). His paper was explained in 4.2 s, and 1.1.0 sent no error report.
  - [ ] The symbols are only on this machine, in the folder of each build. `flutter clean` would delete it.

### F. Trying it from the store

- [x] **T18** Upload to **internal testing** only. The owner uploaded build 4 and accepted the tester invitation (2026-12-30).
- [x] **T19** On a phone with 1.0.2 from Play, holding saved papers and reminders: update, open, explain a paper, listen, share from WhatsApp, open Settings. This upgrade has only been tested on the computer so far.
  - The owner updated his phone from the store and walked the list; he says all of it is fine, the update and the voice included (2026-12-30).
  - His word came about 12 minutes after his paper on 1.0.2, before the two test reminders (40 minutes on) were due. Still to hear from him: the one made by hand rings, and the one linked to the deleted paper does not.
  - On the server his three papers (one on 1.0.2, two on 1.1.0) all succeeded. One report came from 1.1.0 at 21:53, `ANALYSIS_SERVICE` with no stage, from a user created 1.5 s earlier who explained nothing. It fits the usage sync failing at a first launch, which does not stop the app. He is not that user; Google's automatic check of the upload is a guess, not proven. Watch for it in T24.
- [ ] **T20** The same on a phone with Android 12 or later, for the splash (F33).

### G. Going out

The owner wants to go out now (2026-12-31), one step at a time, in this order:

1. Managed publishing on, in the console (owner). Done on 2026-12-31. A trader status declaration was already in review that day.
2. `legal/` to the `gh-pages` branch (T21), with his yes. Done on 2026-12-31.
3. Store page: the texts of [F44-store-texts.md](F44-store-texts.md), the seven pictures of `store/screenshots/ar` in the Arabic page and of `store/screenshots/en-US` in the English one, and the one change in Data safety (owner). The wide picture stays.
4. Build 5 promoted from internal testing to production, with the "what's new" text, and sent for review (owner).
5. After the approval he presses publish.
6. PR into `develop`, then `develop` into `main` (PR #38 has conflicts), tag `v1.1.0+5`, and three days of watching (T23, T24).

Open when it started: T20 was not tried on any phone, and he has not said whether the two test reminders behaved.

- [x] **T21** Publish the new policy just before sending 1.1.0 for review, worded for both versions, so the reviewer and people still on 1.0.x both read something true.
  - Published on 2026-12-31 (`gh-pages` 7f23ff27, from `legal/` at 46f254f3); the live pages match the files byte for byte. To go back: put the content of 8dc813b7 on `gh-pages`.
  - Before that, with the owner's yes, the terms got two lines for versions before 1.1.0 (3 papers a day, and saving by choice), and both pages got the date they take effect, which the terms promise.
- [x] **T22** Send for review with managed publishing on, so the owner chooses the hour.
  - **1.1.0 is public since 2026-12-31, about 02:10 Cairo.** Build 5, the store page and Data safety were sent together at 02:01 (submission 5), and the console said published within a quarter of an hour. The public page then showed version 1.1.0 and the new texts in both languages.
  - No phone lost support: 12,673 before and after. The only warning was the size of the app.
  - Saving the store page leaves a draft; "next" and then "save" is what puts it in the publishing overview.
- [ ] **T23** PR into `develop`, then `develop` into `main` (PR #38 is already open), then the tag `v1.1.0+5` on e6efd88f, the commit build 5 was made from.

### H. After it

- [ ] **T24** Three days of watching: errors, who answers the explanations, quotas, Telegram, and reviews.
- [ ] **T25** `OPERATIONS.md` and `RELEASE.md` brought up to date.

## Things to know

- **Updating deletes the papers saved in 1.0.x and the reminders linked to them.** The owner decided this in F38. "What's new" has to say it.
- **1.0.x stays allowed.** It has no update page, so raising the minimum would only show it a general error.
- **500 a day is far above today's use** and below what the free plans can carry (about 750 by F48's estimate). Telegram warns at 400.
- **Play refuses a used build number.** Local test builds were made as +4, +5 and +6 in October. If any was uploaded, the next free number is used.

## Not in this release

Making the app smaller, the audio player test, and iOS.
