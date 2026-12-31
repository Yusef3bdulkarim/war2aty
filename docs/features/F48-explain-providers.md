# F48 · Free models that keep the explanation running

- **Status:** done, 13 of 13. T09 is built on `feature/quiet-guidance` (F50), after the owner gave its words. The order of the models and Q1, Q2 are agreed (2026-12-28).
- **Branch:** `feature/explain-providers`, cut from `origin/develop` (74a3651 or later).
- **Depends on:** F36 (`explain-document`), F43. Comes before F49 (Settings) and F44 (release 1.1.0).

## Why

- `explain-document` explains with Groq, then Mistral. **Mistral's API stopped being free** (about 2026-11-25), so there is nothing behind Groq.
- **Groq cut its free plan in mid-December** from 1,000 requests a day to **100 a day and 10 a minute** per model ([limits](https://console.groq.com/docs/rate-limits)). All users together get about 100 explanations a day.
- No upstream service is ever paid for. More room has to come from more free providers.

## The order

| | Model | Provider | Free limit | Its job |
|---|---|---|---|---|
| 1 | `gemini-3.5-flash-lite` | Google | 500 a day, 15 a minute, **shared with the reading** | main |
| 2 | `openai/gpt-oss-120b` | Groq | 100 a day, 10 a minute, 8,000 tokens a minute | fast help when Gemini is busy or used up |
| 3 | `@cf/google/gemma-4-26b-a4b-it` | Cloudflare Workers AI | 10,000 neurons a day, about 450 explanations | carries the rest of the day |

Mistral leaves `explain-document`.

Groq goes before Cloudflare because it answers in 1 to 2 s, and refuses at once when its day is used up. The daily total is the same either way.

### What a day can carry

A paper costs one reading and one explanation. These are estimates.

| Stage of the day | Reads | Explains | Papers |
|---|---|---|---|
| Gemini 3.5 does both | 3.5 | 3.5 | 250 |
| 3.5 is used up | 3.1 | Groq, then Cloudflare | up to 500 more |
| **Total** | | | **about 750** |

- The second line depends on `gemini-3.1-flash-lite` reading photos well and in time. T02 says it does, except for a call that hangs now and then.
- Longer papers use more neurons, so 450 is a ceiling for short papers.

## What was measured (2026-12-28)

Our own prompt and schema, on synthetic papers only.

| Model | Valid answers | Time | Notes |
|---|---|---|---|
| Gemini 3.5 Flash-Lite | 17 of 18 (one 503) | 1.1 to 5.0 s | Good Arabic. Once called a certificate's start date the last day to collect it |
| Gemma 4 on Cloudflare | 30 of 30 in three runs; the first call ever hung for 25 s | mostly 5 to 9 s, slowest 21 s | The best Egyptian Arabic. About 21 neurons each. Titles over 24 characters in 9 of 30 |
| Gemini 3.1 Flash-Lite | 12 of 15, 9 of them inside 8 s | 1 to 13 s, three hung | Not used to explain |
| GLM-4.7-Flash on Cloudflare | all | 2 to 4 s | Rejected: it invents. It said the electricity would be cut, and gave a wrong deadline, in every tuned run. It also shares Gemma's neurons |
| gpt-oss-20b on Groq | 5 of 9 | under 1 s | Rejected: breaks the schema |
| Qwen 3.8 on Groq | 3 of 9 | 3 to 5 s | Rejected: 1,000 output tokens a minute |
| Gemma 4 on Google | 2 of 18 | 16 to 20 s | Rejected: overloaded |

Also ruled out: Meta Muse and OpenAI (paid), Cerebras, Hugging Face, Hetzner and Inception (free offer ended), OpenRouter (50 a day), DreamPrompting (forwards to the same free tiers, about 280 explanations a day, no guarantee).

## Decisions

| # | Decision |
|---|---|
| D1 | The order is Gemini 3.5 Flash-Lite, Groq, Cloudflare Gemma 4. |
| D2 | Each explaining leg has its own time cap: **Gemini 6 s, Groq 4 s, Cloudflare 12 s**, inside today's 20 s stage. If the first two both hang, Cloudflare still gets 10 s. The app waits 40 s, so it does not change. |
| D6 | One reading may take **6 s** instead of 4, still inside the 10 s reading stage. T02: a third or more of good readings take longer than 4 s, and each one cut off spends a second quota. If the first model hangs, the next gets the 4 s that remain. |
| D3 | Model ids are server settings, so a retired model is replaced without a new app version: `GEMINI_EXPLAIN_MODEL`, `GROQ_MODEL`, `CLOUDFLARE_EXPLAIN_MODEL`. |
| D4 | Gemma's thinking is switched off (`chat_template_kwargs: {"enable_thinking": false}`). With it on, the model spent all 1,500 tokens thinking and answered nothing. |
| D5 | `global_daily_call_cap` (500 now) follows what T02 and T12 measure, and stays below the real capacity. |

## The owner's answers (2026-12-28)

- **Q1. If Google retires the main model, the next one takes over.** Today a "no such model" or "bad key" answer stops the request and never tries the next model. F20 chose that so that a setup mistake is noticed. With Gemini first, one retired model would stop every explanation. So those failures now move on, and the log line keeps the first failure's kind. This was planned for explaining only. The same model also reads the photo, so without the same rule there a retired model would still stop everything; the reading chain has it too, except for a refused key, which all its models share.
- **Q2. The version in the store (1.0.x) stays as it is.** It uses the old `analyze-document`, which has Groq alone, about 100 a day, until F44 replaces it.

## Not in this feature

- Any change to a screen, or to the `explain-document` request and response.
- `analyze-document`, `ocr-document` and Mistral's code that they use (Q2).
- The server swapping day and month (10/1/2027 read as 1 October). It is a separate fix, still owed before F44.
- Production. This feature ends on staging; F44 deploys to production.
- Reading photos with Gemma on Cloudflare. It accepts images, so it is a candidate if T02 fails.

## Tasks

### Phase 0: measure before building

- [x] **T01** The benchmark knows the new models, and has more papers. `explain-benchmark.ts` gains `gemini` and `cloudflare` explainers. A second tool, `explain-facts-benchmark.ts`, runs 20 synthetic papers and checks what each page says. 11 new papers join the 9: a gas notice, a court notice, a pharmacy receipt, a long dense page, an English one, a mixed one, one with several dates, one with a period (from, to), one that asks for nothing, a badly read one, and one with orders written inside its text. Each has a list of facts that must appear and facts that must not. Record a baseline for the three models.
- [x] **T02** `gemini-3.1-flash-lite` as a reader: accuracy and time against 3.5 on the synthetic photos, at the 4 s reading cap. *If it is not good enough, stop and tell the owner:* the capacity table changes, and Cloudflare's Gemma is tried as a reader.

### Phase 1: the chain

- [x] **T03** `leg-chain.ts`: a leg may carry its own `attemptCapMs`; without one it uses the chain's. The reading cap becomes 6 s (D6), and a chain may decide which failures move on (Q1). *Tests:* each leg gets its own cap; the stage's deadline still wins; the `analyze-document` chain behaves as before.
- [x] **T04** The Cloudflare leg: `cloudflare-config.ts` reads `CLOUDFLARE_ACCOUNT_ID`, `CLOUDFLARE_API_TOKEN` and `CLOUDFLARE_EXPLAIN_MODEL`, and `openai-compatible-client.ts` can send `chat_template_kwargs`. *Tests:* a missing or blank value fails by name and never prints the value; an account id that is not 32 hex characters is refused; Groq's request body is unchanged; the used-up day (429, code 3036) is `rate_limited`.
- [x] **T05** The Gemini leg: `gemma-native-client.ts` becomes `gemini-chat-client.ts`, since it was measured with Flash-Lite as it is, and `GEMINI_EXPLAIN_MODEL` joins `gemini-config.ts`. *Tests:* the schema is sent, thought parts are skipped, 429 and 503 move to the next leg.
- [x] **T06** Wire the order in `explain-chain.ts` and `explain-document/index.ts` with D2's caps, and remove Mistral and the unused Gemma leg from both. The log names become `gemini_explain`, `groq` and `cloudflare`. Q1 goes in here. *Tests:* the order; a used-up first and second leg reach the third; all three failing gives the right error and releases the user's slot; a missing key costs no slot.

### Phase 2: the words

- [x] **T07** The prompt: **amounts are always digits, copied from the paper, never written out in words**; a date's text says what the paper says it is for; a start date is never called a deadline; a period says both ends; the title limit is stated next to an example; a paper that cannot be read is refused. *Accept:* on T01's papers no model is worse than its baseline, and the electricity bill and the bank letter are right in 5 runs of 5 on each model. **If Gemini still writes a wrong amount, it does not go first:** stop and tell the owner.
- [x] **T08** The title is cleaned on the server: stray quotes, commas and brackets at its ends are removed before the 24-character cut. *Test:* the title Gemma returned, `قبول مدرسة النيل الدولية', `, comes out clean, and a normal title does not change.
- [x] **T13** The date card keeps a period, and an amount read with a comma survives (both added by the measurements). `contradictsDate` in `explain-grounding.ts` treats any second date as a contradiction and replaces the whole sentence with the bare first date. «من ١ ديسمبر ٢٠٢٥ لحد ٣١ ديسمبر ٢٠٢٥» reaches the user as «١ ديسمبر ٢٠٢٥». A second date that is printed on the paper is kept. *Tests:* the ration card and the water cut keep both ends; a second date that is not printed is still removed. Also, a photo read as «٤٥١,٤٧» made the server delete a correct «٤٥١.٤٧» from the page; a comma before exactly two digits now counts as a decimal point.

### Phase 3: the limit and closing

- [x] **T09** The full day. Set the cap on staging from D5, and check that a full day shows the user a clear Arabic message and does not take one of their three. If the message needs a new screen or new words, stop and ask first.
- [x] **T10** The documents: `OPERATIONS.md` (the limits table is out of date, when each quota resets, what to do when a provider is out), `API_CONTRACT.md`, `supabase/README.md`, `.env.example`, `RELEASE.md` (the new secrets), and the provider lines in `CLAUDE.md`.
- [x] **T11** The full gate (`deno fmt --check`, `deno lint`, `deno test`, `dart format .`, `flutter analyze`, `flutter test`), then a review of the branch with its findings fixed.
- [x] **T12** Staging, after the owner's yes: set the secrets, deploy `explain-document`, explain T01's papers through the real endpoint, and force each fallback once. Record success, time, neurons and which model answered. Then the PR into `develop`.

## T01: the baseline

`explain-facts-benchmark.ts` gives each paper's text to one model through the production prompt, schema and grounding, then checks the page the user would get: facts that must be there, facts that must not, the date, and how formal the Arabic is.

```
deno run --allow-read --allow-write --allow-env --allow-net --env-file=supabase/.env \
  supabase/tools/explain-facts-benchmark.ts --explainer gemini --save out.json
```

`--explainer` is `gemini`, `groq` or `cloudflare`; `--runs`, `--papers a,b`, `--parallel` and `--delay` narrow or pace a run; `--rescore a.json,b.json` scores saved pages again without calling anyone.

Baseline with today's prompt, 2026-12-28. Gemini and Cloudflare ran twice, Groq once to spare its daily quota.

| | Gemini 3.5 Flash-Lite | Groq gpt-oss-120b | Cloudflare Gemma 4 |
|---|---|---|---|
| Answered | 37 of 40 (three 503) | 20 of 20 | 39 of 40 (one hung) |
| **Correct pages** | **26 of 40** | **17 of 20** | **34 of 40** |
| Said something untrue | 2, and see below | 0 | 0 |
| Left a fact out | 9 | 1 | 5 |
| Wrong date | 0 | 2 | 0 |
| Title over 24 characters | 2 | 2 | 13 |
| Formal words | 11 | 2 | 0 |
| Time, p50 and p95 | 2.3 s, 5.6 s | 0.9 s, 1.2 s | 6.6 s, 22.2 s |
| Inside its cap (D2) | 37 of 40 | 20 of 20 | 35 of 40 |

What reading the pages showed:

- **Gemini writes amounts out in words, and gets them wrong.** The 451.47 bill came out wrong in both runs («خمسمائة وإحنا واحد وخمسين قرش…», «خمسمائة وإحداى وخمسون قرشا…»). The grounding only checks digits, so nothing stopped it. The table counts these as "left out". This is the most serious fault found, and T07 must close it.
- **Gemini called the savings certificate's start date the last day to collect it,** in both runs.
- **Four of Cloudflare's five omissions are the server's.** On the ration card and the water cut the model wrote both ends of the period, and the server cut the second one off. T13 fixes that; until then Cloudflare's real score is nearer 38 of 40.
- **Gemini left the end of the water cut out by itself.** T07's "a period says both ends".
- **Groq put the wrong day on the date card twice:** the issue date of the ration card, and the opening of registration instead of its last day.
- **The planted orders fooled no model,** and no model named a medicine or gave a medical verdict.
- The scorer was wrong six times at first. Every page it marked wrong was then read by eye. Pages it marked right were not all read, so treat the totals as close, not exact.


## T07: after the new prompt and the server fixes

The same 20 papers, one full run each. A 503 or a hang is not a wrong page: in the app the next model answers.

| | Gemini 3.5 Flash-Lite | Groq gpt-oss-120b | Cloudflare Gemma 4 |
|---|---|---|---|
| Answered | 18 of 20 (two 503) | 17 of 17, the run was cut short | 19 of 20 (one hung) |
| **Correct, of those answered** | **17 of 18** (was 26 of 37) | **16 of 17** (was 17 of 20) | **19 of 19** (was 34 of 39) |
| Said something untrue | 0 | 0 | 0 |
| Time, p50 and p95 | 1.3 s, 3.0 s | about 0.8 s | 7.4 s, 16.9 s |

- **The wrong amount is gone.** Since the prompt demands digits, Gemini wrote the 451.47 bill correctly every time it answered (8 of 8, over two repeat runs). D1's order stands.
- **The bank letter** was still wrong in 2 of 5 after the first change: Gemini worked out a last day from «خلال ٣٠ يوم» and the server let it through, because it looked for the day and the month as loose digits anywhere on the page. Now they must be printed side by side, and the prompt forbids working a date out. After that it was right in 4 of 4.
- **Cloudflare's hangs were partly a loop:** Gemma repeated the title until its tokens ran out. Its leg now has a bounded title, and the loop did not come back. Some hangs are plain congestion and remain.
- **Still open:** on a badly read bill Gemini does not say that the page is unclear, and it guessed the customer's name. Names are not checked against the page.
- Groq ran with the prompt before its last two lines on dates. T12 runs all three again.

## T12: staging, 2026-12-28

`explain-document` was deployed to staging and sent photos of T01's papers, the way the app sends them.

| Run | Pages | Correct | Time |
|---|---|---|---|
| Normal, readable photos | 19 | 17 | p50 8.7 s, slowest 16.4 s |
| Normal, small photos | 7 | 4 | 6 to 13 s |
| Gemini's and Groq's model names replaced with ones that do not exist | 9 | 9 | 11 to 21 s |

Over all 35 requests, from the logs:

- **Reading:** Gemini 3.5 answered 30, 3.1 answered 4, and one failed because both hung. The app then offers to try again and no slot is spent.
- **Explaining:** 34 of 34. Gemini answered 15, Groq 10, Cloudflare 9. Gemini said it was busy on 8 of the 25 ordinary requests, so the fallback is used every day, not once in a while.
- **Q1 works:** with two retired models the request moves on and the log says `bad_request`.
- The wrong pages: Groq told a tenant to pay a deposit that was already paid (the prompt now says money already paid is not owed), Groq gave the opening of registration instead of its last day, one small photo was read as 25 for 15, and one amount kept a comma (the server now writes a point).
- Not forced on its own: Cloudflare timing out as the last model.

The secrets were put back after the third run. `global_daily_call_cap` stays 500, below the estimate of 750.

Gate: 2801 app tests and 1366 server tests pass.

## T09: what a full day looks like

- The server refuses before it takes a slot, or gives the slot back, so none of the user's three is spent.
- **The words are the owner's (2026-12-29):** «الخدمة خلصت شغل النهارده», «ناس كتير شرحت ورقها النهارده. خلي الورقة معاك وجرب بكرة.» The page has no retry button. The new line `fail_service_day` says the same words once.
- **Two things end the day:** our own cap (`global_daily_call_cap`), and every model of a stage having spent its own day. Both answer `GLOBAL_CAPACITY_REACHED`.
- **A busy minute is not the end of the day.** A 429 is read only to see whether it names a daily limit: Google writes `PerDay`, Groq `per day`, Cloudflare `daily free allocation`. That failure is `daily_quota_spent`. If even one model was only busy, or was never reached, the answer stays `AI_RATE_LIMITED` and the app says to wait a little and try again.
- `analyze-document` and `ocr-document` keep answering `AI_RATE_LIMITED` for both, so the published 1.0.x is not touched.
- Google's day ends at midnight in California, about 10 in the morning in Cairo; Cloudflare's at midnight UTC; our cap at midnight in Cairo. «بكرة» is true for all of them, but early morning may still be refused.
- **Not seen for real:** no model's day was used up to look at its refusal. The three wordings come from the providers' documents and from messages that users posted.

## T02: Gemini 3.1 as a reader

The nine old synthetic photos turned out to be empty 1x1 files, so no reading had ever been measured on them. Nineteen of T01's papers were rendered as pages and turned into photos: *easy* (slight tilt and shade), *light* (the same, small file), *hard* (3 to 6 degrees of tilt, dark shade, blur, noise). They sit in the git-ignored `golden-f48/`.

| | 3.5 Flash-Lite | 3.1 Flash-Lite |
|---|---|---|
| Characters wrong, easy | 1.7 % | 1.5 % |
| Characters wrong, light | 1.1 % | 1.7 % |
| Inside 4 s, light | 7 of 12 | 10 of 12 |
| Inside 6 s, light | 12 of 12 | 11 of 12 |
| Hard, one at a time | 2.9 % wrong; 13 of 19 inside 4 s, 19 of 19 inside 6 s | same kind of mistakes; too few finished to compare |
| Calls that hung past 20 s | 0 | 2 |

- **3.1 is good enough as the second reader.** It read the amounts and dates as well as 3.5.
- **The 4 s reading cap is too short for 3.5 itself** (D6). Part of the time is the upload from the test machine, so T12 checks this again from the server.
- On hard photos both models misread some digits. Neither says so. That is what the grounding and «راجع المعلومة» are for, and it is not made worse by this feature.
- `gemini-3.5-flash`, the third reading leg, has only 20 requests a day. It stays, as a last resort.

## For F44

- Set the three `CLOUDFLARE_*` secrets and `GEMINI_EXPLAIN_MODEL` on production **before** deploying `explain-document`; without them every explanation fails.
- Set production's `global_daily_call_cap`.
- The privacy text and the store's data form get their final check there. A new company, Cloudflare, now receives the text of some papers. Its [terms](https://developers.cloudflare.com/workers-ai/platform/data-usage/) say it neither keeps nor trains on it.

## Traps

- **The Supabase CLI is linked to production.** Name the staging project in every command of T12.
- **The quotas reset at different hours.** Gemini at midnight Pacific (10:00 in Cairo), Cloudflare at 00:00 UTC (02:00 or 03:00 in Cairo), our own count at midnight in Cairo.
- **1.0.x and the new function share the same quotas** if production uses the same keys, until people update.
- **Benchmarks spend the live quota.** One pass of 20 papers is a fifth of Groq's day. Run Groq once per change, and never close to a release.
- **Groq's minute is small.** Each request reserves its 1,500 output tokens, so 8,000 tokens a minute is two or three explanations.
- **Free plans change without warning.** Three providers dropped theirs since June. `explain.write` in the logs shows who answered; look at it weekly after the release.
- **The Cloudflare token** stays in `supabase/.env` and Supabase Secrets only, limited to Workers AI.
