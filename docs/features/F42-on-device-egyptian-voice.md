# F42 · The Egyptian voice: tiny-voca on the phone, phonemes from the server

- **Status:** plan, not started. Written 2026-12-10 at the end of the spike; the owner answers the open questions (§"Open for the owner") before T01.
- **Branch:** to be cut after F39+F40 merges (it rewrites the reading F39+F40 ships). Spike evidence lives on `spike/tiny-voca-egyptian-tts` (`fa82ecc` → `8336e1d`), findings in [`spikes/tiny-voca/README.md`](../../spikes/tiny-voca/README.md).
- **Research behind the choice:** `reports/بدائل الصوت المصري بدون حدود.md` (local, not committed).
- **Progress:** 0 / 36

## Why this feature exists

The result page is read by Gemini Live. Live is a chat model, not a reader: it skipped a whole `todo` card and was still accepted as `nearVerbatim` (T52 run 4), improvised dates when a card carried only a label (T52f), and runs on a free tier whose limits are Google's. The owner wants a voice with **no external quota, no cost, and real Egyptian Arabic**, and does not accept the phone's built-in TTS as the answer.

[`oddadmix/tiny-voca-neural-egyptian-code-switching`](https://huggingface.co/oddadmix/tiny-voca-neural-egyptian-code-switching) (5.73M parameters, Apache-2.0 weights, a male and a female Cairene voice, Egyptian with English mixed in) passed every spike gate:

| Gate | Result |
|---|---|
| Owner's ear, 60 app-like files | natural, truly Egyptian; numbers, dates, amounts, phones, brand names read correctly once digits are ASCII |
| Realme 6 (Helio G90T), ONNX, 2 threads | RTF 0.042 (24× real time), first sentence ~0.2 s, load ~0.5 s, +100–150 MB RSS, audio identical to the PC's |
| Phonemes on the server (espeak fork as WASM) | 0 mismatches against the native build on 3,251 words, desktop and staging |
| Staging cost per page (150 words) | 41–58 ms phonemizing + 250–325 ms cold start; bundle 17 MB of the 20 MB limit |

A reader that is handed the page's exact phonemes cannot skip or improvise a card, and its per-token durations give every card's start and end exactly — the highlight no longer guesses.

## Decisions already taken (owner, 2026-12-10)

- **D1.** Use tiny-voca as published. The training-data source is not to be asked about or re-raised.
- **D2.** Ship **both** voices; the user picks one in settings. Reverses F37's single voice.
- **D3.** **Path A:** the text→phoneme front end runs on **our server**. The GPL-3.0 espeak-ng fork is never distributed inside the app; the phone runs only the ONNX model (Apache-2.0) through ONNX Runtime (MIT).
- **D4.** No paid tier anywhere. Supabase free limits apply: 20 MB per function after bundling, 256 MB memory, 2 s CPU per request.

### Derived from the spike, not asked

- **Digits are folded to ASCII before the front end** (`٠–٩` → `0–9`); the front end silently drops Arabic-Indic digits.
- **Phonemizer = hybrid C entry point** (`spikes/tiny-voca/wasm/phonemizer.c`): espeak initialized once per worker; ordinary words through `espeak_TextToPhonemes`, words in espeak's `[[...]]` notation through the phoneme trace (the only path that stresses them like the CLI). Anything else breaks parity.
- **Parity is the test oracle.** The Python front end is the reference; every TypeScript port step must reproduce its token ids and stress exactly on a golden corpus.
- **Release builds** need `-keep class ai.onnxruntime.** { *; }`; two intra-op threads is the measured optimum on the target phone.

## Open for the owner

Answer before T01. A recommendation is given for each; nothing is built on a guess.

1. **Where the phonemes are made.** (a) Inside `explain-document`, returned with each card — one round trip, the card text and its phonemes can never disagree, but its bundle grows from 0.9 MB to about 18–20 MB and every explain pays the cold start. (b) A separate `speech-tokens` function the app calls after explain — its own 2 s CPU budget and bundle, one more round trip (~0.6 s). **Recommended: (b)**, because the bundle limit is the tightest constraint and (a) leaves no room for the English data (T07).
2. **Model delivery.** Bundled in the app (+~55 MB per device today: ORT 29 MB + model 25 MB) or downloaded once after install. **Recommended:** bundle for now, shrink in T33 (operator-reduced ORT, fp16 model).
3. **Replay.** (a) Keep saving an encrypted audio file per paper, as today. (b) Save the paper's phonemes and re-synthesize on replay (~2 s compute for a page, no audio file, no encoder). **Recommended: (b)** — smaller, deterministic, and the voice setting then applies to old papers too.
4. **When the ONNX model cannot run** (load failure, out of memory). Fall back to the device TTS with the existing notice, or show the read-failure state. **Recommended:** device TTS as the explicit, announced fallback — never silent.
5. **The voice setting needs a design.** There is no artboard for a voice picker (row, two options, a short preview of each voice, the default). Per CLAUDE.md no UI is written without one. Which voice is the default?
6. **Gemini Live goes completely** (`live-token`, the Live session, verbatim checking, transcript alignment) **or stays behind a flag for one release.** **Recommended:** remove it once T27 passes on the device.
7. **Reading speed.** Keep the player's speed control on the synthesized audio, or use the model's own `speed` input. **Recommended:** the model's `speed` (better quality at 1.25×/1.5× than time-stretching), if T25 shows it sounds right.

## Scope fence — not in this feature

- The OCR and the explanation themselves (F20, F36). Only the voice changes.
- Home (F41).
- New fixed-line wording; F42 re-voices the existing lines, it does not rewrite them.
- iOS device testing beyond a build check — the owner has no iPhone on hand (to confirm).

## How every task is run

The owner's per-task loop, unchanged from F39+F40:

1. Implement on **Sonnet 5.5**.
2. Gate: `dart format .`, `flutter analyze`, the touched tests (full `flutter test` at each phase end), and `deno test` for server tasks — read the counter lines; exit code 0 is not a pass.
3. Self-review with `/flutter-code-review`.
4. **Stop; the owner switches to Opus 5.** The main agent reviews the diff, every finding fixed before commit.
5. On Opus, one commit per task (`feat(f42): … [T##]`), pushed.
6. Tick the task here with its findings inline, in the same commit.
7. **Stop; the owner switches back to Sonnet 5.**

The branch merges only after the final device list (T36) passes.

## Phases

### Phase A — the reference and the phonemizer (server, no app change)

- [ ] **T01** Golden corpus. A Docker tool (from `spikes/tiny-voca/Dockerfile`) runs the Python front end over a fixed corpus — the 30 app lines, the 330 spike sentences, 2,000 corpus lines, plus hand-written cases for every number/date/amount/phone/time shape, English brand names, the article `الـ` before English words, and very long lines — and writes `{text, tokens, stress}` fixtures. Committed compressed; the tool and its pinned model revision recorded.
- [ ] **T02** The phonemizer build. Move `wasm/Dockerfile` + `phonemizer.c` to `supabase/tools/phonemizer/`, pin the emscripten version, write the fork's source hash and the GPL notice beside the outputs. Output: `phonemizer.wasm`, `phonemizer.mjs`, the `arz` data files.
- [ ] **T03** Fit the bundle. Measure bundle size with the dictionary gzip (16.3 MB) vs xz (9.8 MB, needs a pure-TS decoder) vs brotli if the runtime's `DecompressionStream` supports it, plus the English data (T07). Choose the format; the function must stay under 20 MB with ≥1 MB headroom.
- [ ] **T04** `Phonemizer` in `_shared/speech/`: loads once per worker, exposes `phonemizeWord`. Test: the 3,251 recorded words → 0 mismatches against the native outputs (fixture from the spike).

### Phase B — the front end in TypeScript (parity with Python at every step)

Each task ports one stage and adds its golden-subset parity test; a stage is done only at 0 mismatches.

- [ ] **T05** `clean` + digit folding + sentence splitting (`tiny_voca/infer.sentences`).
- [ ] **T06** `normalize` (951 lines): numbers, dates, times, amounts, phones, units → Egyptian words.
- [ ] **T07** English runs: `dizione` normalize/convert/engine + the CMUdict lexicon + its 95-line GRU G2P (weights from `g2p.npz` re-exported to a compact binary).
- [ ] **T08** Egyptian lexicon, variants, homographs (`lexicon`, `variants`, `homographs`).
- [ ] **T09** Gender of address (`gender`, 1,448 lines, mostly data tables).
- [ ] **T10** Sandhi and post-processing (`sandhi`, `postprocess`), and the `الـ` + English article rule.
- [ ] **T11** `pipeline` + `tiny_voca/text` tokenization → `{tokens, stress}` per sentence. Full golden corpus at 0 mismatches.
- [ ] **T12** Contract: the `speech` shape (per card: sentences of `tokens`/`stress`), versioned, in `docs/API_CONTRACT.md` and §33. Where it is returned follows answer 1.
- [ ] **T13** The endpoint (per answer 1), auth and quota like the rest, no text or phonemes in any log. Integration test against the local stack; CPU measured on staging for the longest allowed page.
- [ ] **T14** Deploy to staging; production stays dark.

### Phase C — synthesis on the phone (domain/data, no UI)

- [ ] **T15** `flutter_onnxruntime` 1.10.0 added with justification (latest stable, maintained); R8 keep rule; the Kotlin-incremental workaround only if this machine still needs it.
- [ ] **T16** Domain: `SpeechSynthesizer` interface + `SynthesizedSentence` (samples, per-token durations); `Result` errors as `AppFailure`.
- [ ] **T17** Data: ONNX implementation, 2 threads, session created once, model from assets (or the download of answer 2).
- [ ] **T18** Card spans from durations (replaces transcript alignment for this engine); exact by construction.
- [ ] **T19** `ReadPaperAloud` on the new engine: sentence by sentence, first sentence playing while the next is synthesized; cancellation and pause as today.
- [ ] **T20** Replay per answer 3.
- [ ] **T21** Fallback per answer 4, explicit and announced.
- [ ] **T22** The voice preference: domain + storage (no UI yet), default per answer 5.

### Phase D — the fixed lines

- [ ] **T23** A tool that voices every line of [`F37-voice-lines.md`](F37-voice-lines.md) in both voices through the Python reference (the owner runs it or it runs in Docker here); assets per voice.
- [ ] **T24** The fixed-line player picks the asset of the chosen voice. Retires T52d's clipped «دوس».

### Phase E — UI (needs the design of answer 5)

- [ ] **T25** Voice picker in settings, with a preview of each voice, per the approved design; RTL, Large Text, the four states. Speed per answer 7.
- [ ] **T26** Result screen: highlight follows the exact spans; nothing else changes visually.

### Phase F — Gemini Live leaves (per answer 6)

- [ ] **T27** Device check before removal: five papers read by the new engine on the Realme 6.
- [ ] **T28** Remove the Live read path from the app (session, token data source, verbatim verifier, transcript alignment, Live fallback ladder) and their tests.
- [ ] **T29** Remove `live-token` and its secrets from the server; staging first.
- [ ] **T30** Privacy and docs: the page text now goes only to our own server for phonemes; check every `AppStrings` privacy line still holds (`app_strings_test`), update `CLAUDE.md`'s Backend line and F37's status.

### Phase G — size, speed, polish

- [ ] **T31** First-audio latency on the device: target ≤1 s from the result screen opening to the first word.
- [ ] **T32** Memory: peak RSS on the Realme 6 while reading the longest page; no OOM with the camera screen in the back stack.
- [ ] **T33** Shrink: operator-reduced ONNX Runtime build and/or fp16 model; measure size and that the audio is unchanged by ear.
- [ ] **T34** The GPL boundary written down: what runs where, the fork's source offer, nothing GPL in the app bundle (checked by listing the APK).

### Phase H — the device pass

- [ ] **T35** Journeys and the full gate.
- [ ] **T36** Final device list on the Realme 6: both voices; a paper with every card; numbers/dates/amounts/phones; English names; pause/resume; replay; voice change then replay of an old paper; airplane mode on an old paper; the fallback forced; first-audio time and memory recorded. Every problem found is fixed and re-run.

## Risks

| Risk | Mitigation |
|---|---|
| The 20 MB bundle limit (dictionary 16.3 MB gzip + English data) | T03 first; xz or brotli; the separate endpoint of answer 1 |
| The TS port drifts from Python | golden parity at every stage (T01, T05–T11); the Python reference stays runnable in Docker |
| Cold start on every request (~0.3 s seen on staging) | acceptable for a page; measured again in T13 |
| App size +55 MB | T33; answer 2 |
| Upstream model or fork disappears | pin the revision; keep copies of the weights, the ONNX file and the fork source with the project's assets |
| GPL code leaks into the app | D3; T34 checks the APK |
| Voice quality on unusual text | the golden corpus grows with every case the device pass finds |

## Definition of done

36 / 36 ticked with findings inline; golden parity at 0 mismatches; the full gate green with counters read; T36 passed on the device; Gemini Live gone (or flagged, per answer 6); one PR into `develop`.
