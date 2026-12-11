# F42 · The Egyptian voice: tiny-voca on the phone, phonemes from the server

- **Status:** plan, not started. Written 2026-12-10 at the end of the spike; the owner answered the open questions the same day (D5–D10) and the roadmap questions (D11–D14); the voice-picker design and the default voice are still owed before T25.
- **Branch:** `feature/on-device-voice`, cut from `develop` at `908a8c7` (F39+F40 merged, PR #46). Spike evidence lives on `spike/tiny-voca-egyptian-tts` (`fa82ecc` → `8336e1d`), findings in [`spikes/tiny-voca/README.md`](../../spikes/tiny-voca/README.md).
- **Research behind the choice:** `reports/بدائل الصوت المصري بدون حدود.md` (local, not committed).
- **Progress:** 5 / 36 (T06 split into T06a–T06e; T06a, T06b, T06c and T06d done)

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

## Answers (owner, 2026-12-10)

The owner accepted every recommendation:

- **D5.** Phonemes come from a **separate `speech-tokens` function**, called by the app after explain. `explain-document` is untouched.
- **D6.** The model and ONNX Runtime are **bundled in the app** (~+55 MB per device today); T33 shrinks them.
- **D7.** **Replay re-synthesizes from saved phonemes**; no audio file is stored for new papers, and a voice change applies to old papers too.
- **D8.** When the model cannot run, the **device TTS reads the page with the existing announcement** — never silently.
- **D9.** **Gemini Live is removed completely** once T27 passes on the device.
- **D10.** Reading speed uses the **model's own `speed` input**, confirmed by ear in T25.

### Roadmap decisions (owner, 2026-12-10)

From [`roadmap-review-2026-12-10.md`](roadmap-review-2026-12-10.md); the owner accepted all six proposals.

- **D11. F42 before F41.** F41's play button in مستنداتي and its details screen are built on F42's replay (D7), not on the Live audio path T20/T28 rewrite or delete. The build stays unreleasable until F41 lands.
- **D12. Settings keeps the voice picker and one speed, nothing from the old reader.** Because F42 now comes first, **T25 does the whole Settings change**: it removes the old device-TTS speed and voice-preview rows (`SettingsState.defaultReadingSpeed`, `defaultReadingVoice`, `voicePreviewPlaying` and the use cases only they use) and adds the voice picker plus one speed row on the same store the result screen already uses. F41 deletes the old reader (`audio_reader`, `document_details_screen`, `AudioReaderCubit`) with the legacy مستنداتي and does not touch Settings.
- **D13. Numbering and order after F42:** Share from WhatsApp is **F45** (F42 is this feature). F41 next, starting with one small task for the «٣ بالليل» card for 15:00 (`paperAppointmentTime`) and the unchecked hour inside `date.text`; then F45; then **F43 after F42**, its narration and «؟» clips voiced with T23's tool in the new voices; then F44 with the privacy rewrite.
- **D14.** Stale PR #42 (`feature/voice-spine` → `main`) closed without merging; F37 reached `develop` through #43.

### Still open

- **The voice picker has no design**, and the **default voice** is not chosen. Per CLAUDE.md no UI is written without an approved design. **How it will be settled (owner, 2026-12-10):** when T25 is reached, Claude first makes **three completely different designs** of the voice picker (settings row, the two voices, a short preview of each, the default), the owner picks one, and only then is the UI written. Everything before T25 proceeds without it.

## Scope fence — not in this feature

- The OCR and the explanation themselves (F20, F36). Only the voice changes.
- Home, مستنداتي and the paper details screen (F41), including deleting the old reader (D12).
- The «٣ بالليل» time and the `date.text` hour check (F41's first task, D13).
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

- [x] **T01** Golden corpus. A Docker tool (from `spikes/tiny-voca/Dockerfile`) runs the Python front end over a fixed corpus — the 30 app lines, the 330 spike sentences, 2,000 corpus lines, plus hand-written cases for every number/date/amount/phone/time shape, English brand names, the article `الـ` before English words, and very long lines — and writes `{text, tokens, stress}` fixtures. Committed compressed; the tool and its pinned model revision recorded.
  - **Tool:** `supabase/tools/speech_golden/` (`Dockerfile`, `generate_golden.py`, `app_lines.txt`, `cases.txt`). The image downloads the model repo at revision **`608ae27657690b44f18559a44f68b743e7c5604e`** (checked against `espeak-ng-arz.tar.gz` sha256 `d6d1c644…030f`, the same bytes the spike used), builds the fork, and pins torch 2.15.0 (CPU, only imported), numpy 2.5.5 (the English G2P runs on it) and huggingface_hub 2.7.0. Run from the repo root: `docker build -t war2aty-speech-golden -f supabase/tools/speech_golden/Dockerfile supabase/tools/speech_golden`, then (PowerShell) `docker run --rm -v "${PWD}:/repo" war2aty-speech-golden`.
  - **Output:** `supabase/tests/fixtures/speech/golden.jsonl.gz` (674 KB), with `NOTICE.md` beside it (sources and licenses; the corpus and phonemes come from the GPL-3.0 fork; test data only, never bundled). Line 1 is `meta` (revision, front-end fingerprint `a42511df…`, library versions, counts); each later line is `{source, text, utterances: [{text, tokens, stress, ipa, unknown}]}`. The utterances follow `speak_text` exactly, without synthesis: Arabic-Indic digits folded, `finished` → `sentences` → passage/sentence addressee → `phonemize`, and `shorter` when a piece is over `max_tokens − 12` = 500. `ipa` is the per-run IPA (`Phonemized.diacritized`), so a TS stage that drifts can be located before the tokens differ.
  - **Inputs (2,132 records):** the 12 fixed lines parsed from `F37-voice-lines.md`, the 30 app lines, 90 hand-written cases, and the first 2,000 rows of `arz_100k.jsonl.gz`, **`raw` column**: punctuation, Latin and digits as people write them, which the spike's `text` column had stripped. The "330 spike sentences" are the 30 app lines plus the first 300 of those rows, so they're already included.
  - **Result:** 0 errors, 0 unknown symbols; 3 records have nothing to read (`🙂`, `...`, `—`), as expected. The longest utterance is 402 tokens. The two long paragraphs split into 4 and 15 utterances. Two runs gave byte-identical files (sha256 `a6f03c6e…f585`; gzip `mtime=0`).
  - **For later tasks:** (1) The deno tests run with `--allow-env --allow-net` only; reading this fixture needs `--allow-read` in `deno.json`'s task **and** in CI (`.github/workflows`), added by the first task that reads it (T04/T05). (2) `shorter`'s other trigger, too many **frames** (`UtteranceTooLong`), needs the model and is not in the fixture; the phone has to handle it in T19. (3) No case reaches the `word_too_long` error: a 352-letter word with no spaces is still one 141-token utterance. (4) The reference reads **`15:00` as «الساعة تلاتة»**, with no part of the day. That's the same ambiguity as the «٣ بالليل» card (D13). Parity copies it; whether the text sent to `speech-tokens` should carry the part of the day is for T12/F41 to decide.
  - **The spike's model files** sit in an old session's scratchpad (`…/s/798357644593/scratchpad/tiny-voca/`), which a cleanup can wipe. The tool no longer needs them; the Risks row "keep copies of the weights, the ONNX file and the fork source" still does.
- [x] **T02** The phonemizer build. Move `wasm/Dockerfile` + `phonemizer.c` to `supabase/tools/phonemizer/`, pin the emscripten version, write the fork's source hash and the GPL notice beside the outputs. Output: `phonemizer.wasm`, `phonemizer.mjs`, the `arz` data files.
  - **Tool:** `supabase/tools/phonemizer/` (`Dockerfile`, `phonemizer.c` unchanged from the spike, `NOTICE.md`). Three stages: `source` fetches `espeak-ng-arz.tar.gz` from the model repo at revision `608ae27…` with `ADD --checksum=sha256:d6d1c644…030f` (the same archive as T01, the build fails on any other bytes); `native-data` builds the fork natively and keeps the six `arz` data files; `wasm` builds only the library (`--target espeak-ng`, so the spike's CLI and its `optind` patch are gone) with **`emscripten/emsdk:7.0.4@sha256:b464d7eb…8f8d`** and links `phonemizer.c` with the spike's flags. The last stage is `scratch`, so `--output` writes the files straight to disk, no container run. From the repo root: `docker build -f supabase/tools/phonemizer/Dockerfile --output type=local,dest=supabase/tools/phonemizer/out supabase/tools/phonemizer`.
  - **Output** (`out/`, git-ignored; T03 decides what gets bundled and how it is compressed): `phonemizer.mjs` 59,602 B, `phonemizer.wasm` 375,393 B, `espeak-ng-data/` (`phontab`, `phonindex`, `phondata`, `intonations`, `arz_dict` 40,952,486 B, `lang/sem/arz`), `COPYING` (the fork's GPL-3.0 text), `NOTICE.md`, and `BUILD.txt` (model repo + revision, the archive's sha256, the `emcc` version line, and the sha256 of every output).
  - **Checks:** the six data files are byte-identical to the T01 image's native build (the data the golden fixture was made with); `phonemizer.wasm` and `.mjs` are byte-identical to the spike's tested build; the spike's `phonemizer_probe.ts` in hybrid mode over the 3,251 recorded words gives output identical to `native.txt` (0 mismatches; Deno 2.9.4, 3 rounds 369–410 ms); a second build with `--no-cache` produced an identical `BUILD.txt`, so the build is deterministic. No Dart or TypeScript changed, so no `flutter`/`deno` gate applies to this task.
  - **For later tasks:** (1) The 3,251-word list and its native outputs that T04 tests against are committed beside the golden file as `supabase/tests/fixtures/speech/phonemizer_words.txt` and `phonemizer_native.txt` (copied from the spike's scratchpad, owner's ask, 2026-12-11). (2) The `source` and `native-data` stages use `python:3.12-slim` by tag, like T01; a drift would show as a changed hash in `BUILD.txt`. (3) `NOTICE.md` releases `phonemizer.c` under the same GPL-3.0-or-later terms as the fork it links (owner confirmed, 2026-12-11; T34 writes the full boundary).
- [x] **T03** Fit the bundle. Measure bundle size with the dictionary gzip (16.3 MB) vs xz (9.8 MB, needs a pure-TS decoder) vs brotli if the runtime's `DecompressionStream` supports it, plus the English data (T07), all in the `speech-tokens` bundle. Choose the format; the function must stay under 20 MB with ≥1 MB headroom.
  - **Decision: brotli** (quality 11, window 24), decoded with `brotliDecompressSync` from `node:zlib`. The phonemizer build now writes `espeak-ng-data/arz_dict.br` (10,289,859 B) next to the raw `arz_dict`, with Debian's `brotli` 1.1.0 in the `native-data` stage; its version line is in `BUILD.txt`. Every T02 hash is unchanged. The edge runtime decodes the file to the exact bytes of `arz_dict` (sha256 `eb56dfe1…9eb8`).
  - **What the 20 MB counts.** The CLI (2.109.1) bundles the function into an eszip, compresses that with brotli quality 6, prefixes `EZBR` and uploads it; the "script size" it prints is the length of that compressed body. The spike's "17 MB" was this number. The docs only say "20MB (after bundling using CLI)", so it is not proven whether the platform checks this compressed size or the raw eszip. **T14's first deploy must read the printed script size and confirm.**
  - **Measured.** Four skeleton functions bundled with `edge-runtime bundle` (v1.74.2, the local stack's runtime), each importing `supabase-js` (as the real function will, for auth and quota) and `phonemizer.mjs`, with the wasm, the small espeak files, `g2p.npz` (a stand-in for T07's binary) and the dictionary plus `lexicon.tsv` in the given format. The upload is computed like the CLI does it:

    | dictionary + lexicon | raw eszip | upload | verdict |
    |---|---|---|---|
    | gzip -9 | 27.13 MiB | 20.09 MB | over the limit before any front-end code |
    | **brotli q11** | 21.31 MiB | **13.99 MB** | **~6 MB headroom** |
    | xz -9e | 20.85 MiB | 13.52 MB | only 0.47 MB smaller than brotli |
    | uncompressed | 53.16 MiB | 18.41 MB | under 1.6 MB headroom; 53 MiB raw |

    For comparison, `explain-document` alone is 8.36 MiB raw and 0.91 MB uploaded. Nearly all of that is `supabase-js`, which compresses well.
  - **Files on their own:** `arz_dict` 40,952,486 B → gzip 16,255,273 / brotli 10,297,103 / xz 9,806,752. English data from the model repo: `lexicon.tsv` 3,454,357 → gzip 855,401 / brotli 707,672 / xz 718,080. `g2p.npz` 1,840,104 holds 458,682 float32 weights (1.83 MB raw), and no format shrinks it below 1.68 MB. It stays float32 for parity, and T07 picks its binary layout. `homographs.json`, `align.json` and the `dizione` data `.txt` files are about 120 KB together.
  - **Decoding.** `DecompressionStream("brotli")` exists in desktop Deno 2.9.4 but **not** in edge runtime v1.74.2 (Deno 2.1.4), which throws `TypeError`. That runtime has `node:zlib` `brotliDecompressSync`, and that is what decodes the file. `zstd` is in neither. Time to decode the 41 MB dictionary, steady state after warm-up: edge runtime brotli 0.36–0.55 s against gzip 0.23–0.40 s; desktop Deno brotli 0.32–0.45 s, gzip 0.40–0.59 s, xz 1.03–1.20 s with a WASM decoder (`xz-decompress`; a pure-TS decoder would be slower). The first requests after start were slow on this machine for both formats (up to 3.8 s), so the timings are noisy. xz is out because every hosted request starts cold (spike) and has a 2 s CPU limit; it costs about 3× brotli's decode time to save 0.47 MB.
  - **For later tasks:** (1) T04 loads `arz_dict.br` through `brotliDecompressSync` and writes the result into the WASM FS once per worker. Brotli's hosted cold-start cost against the spike's gzip (234–325 ms) is not yet known; **T13 measures it on staging**, inside the 2 s CPU budget. (2) T07 ships `lexicon.tsv` as brotli the same way and picks the G2P weights layout; the table above already counts both. (3) If T14 shows that the platform counts the *raw* eszip, brotli is over the limit (21.3 MiB) unless `speech-tokens` drops `supabase-js`, which takes about 8 MiB off the raw size. (4) A Git Bash `docker build … --output` was killed (exit 137) during export on this machine; the same command in PowerShell worked.
- [x] **T04** `Phonemizer` in `_shared/speech/`: loads once per worker, exposes `phonemizeWord`. Test: the 3,251 recorded words → 0 mismatches against the native outputs (`phonemizer_words.txt` → `phonemizer_native.txt`, committed in T02).
  - **Code:** `supabase/functions/_shared/speech/phonemizer.ts`. `loadPhonemizer()` keeps one promise per worker, so concurrent first calls share one load. The load reads the wasm, writes the five small data files into the WASM FS under `/espeak/espeak-ng-data/`, decodes `arz_dict.br` with `brotliDecompressSync` into `arz_dict`, then calls `war2aty_init("/espeak")`. A non-zero status throws `PhonemizerInitError` (the status only, no text). A failed load is not retried in the same worker: the platform recycles workers, and nothing asked for a retry.
  - **`phonemizeWord` is the spike's "hybrid" mode.** A word that carries phoneme input (`[[…]]`, 111 of the 3,251) goes through `war2aty_phonemize_trace` (the synth path, as the native `espeak-ng` CLI does); every other word goes through `war2aty_phonemize` (`TextToPhonemes`). The output is trimmed. With the fast path alone the same 111 words mismatch, so the branch is needed.
  - **Assets** live in `supabase/functions/_shared/speech/assets/`: `phonemizer.mjs`, `phonemizer.wasm`, `espeak-ng-data/{phontab,phonindex,phondata,intonations,arz_dict.br,lang/sem/arz}` (the raw `arz_dict` is not shipped), and `COPYING`, `NOTICE.md`, `BUILD.txt` for the GPL. All copied unchanged from T02's `out/` (every sha256 matches `BUILD.txt`), 11,478,651 B in all. `deno.json` excludes the folder from `fmt` and `lint`: a bare `deno fmt` would rewrite the generated `.mjs` and break its pinned hash, and `deno lint` finds 593 problems in it.
  - **Tests:** `supabase/tests/unit/speech-phonemizer.test.ts`: the 3,251 words give **0 mismatches** (about 1 s, load included), and `loadPhonemizer` returns one instance across concurrent and later calls. `--allow-read` added to the `deno.json` test task, CI's backend job, and the run commands in `README.md`, `CONTRIBUTING.md` and `supabase/README.md` (feature files keep the old command as history). Full backend suite: 1059 passed, 0 failed, 73 ignored (the integration skips). No Dart changed, so no `flutter` gate.
  - **For later tasks:** (1) The assets are read with `Deno.readFile` relative to the module, so the `speech-tokens` function (T12) must list `_shared/speech/assets/**` in its `static_files` in `config.toml` or the deployed worker will not find them. T14 confirms this on the first deploy. The `.mjs` is imported, so it is bundled anyway. (2) `deno fmt --check` already reports three older unformatted files (`supabase-error-report-store.ts`, `analysis-provider.ts`, `openai-compatible-client.ts`); T04 did not touch them.

### Phase B — the front end in TypeScript (parity with Python at every step)

Each task ports one stage and adds its golden-subset parity test; a stage is done only at 0 mismatches.

- [x] **T05** `clean` + digit folding + sentence splitting (`tiny_voca/infer.sentences`).
  - **What "clean" is.** The text clean before the phrase split, `tiny_voca.text.normalize` (NFC, quotes, number separators held, tatweel, `+`/`&`, brackets, hyphens, `Node.js` → `Node dot js`, digit/Arabic boundary). It is ported as `cleanText` so it does not clash with T06's `normalize`. `arz_frontend.clean.clean_phonemes` is imported by `pipeline` but never called on the inference path (only `validate_vocab`/`validate_tts_tokens` are), so it is not ported.
  - **Code** in `supabase/functions/_shared/speech/`: `sentences.ts` (`foldDigits` for `٠–٩` only, `finished`, `sentences`), `clean-text.ts` (`cleanText`, `HELD_NUMBER_SEPARATOR` = U+E0A1/E0A2/E0A3 for `. , :`), and `python-text.ts` for Python's character classes, checked over every code point in the reference image (Python 3.12.16, Unicode 15.0): `\s` is 29 code points (JS `\s` lacks `\x1c–\x1f` and `\x85`, and adds U+FEFF); `isalnum` is exactly `\p{L}|\p{N}`; `\d` is `\p{Nd}`; `str.strip()` keeps U+FEFF where JS `trim()` drops it. The abbreviation regex has no `u` flag, so `\b` and `/i` stay ASCII-only, as with Python's `re.ASCII | re.IGNORECASE` (a Kelvin sign before a dot still ends a sentence).
  - **Oracle.** `golden.jsonl.gz` has no sentence list, so `supabase/tools/speech_golden/generate_sentences.py` runs the reference on every golden text in the same image and writes `supabase/tests/fixtures/speech/sentences.jsonl.gz` (164 KB; 5,403 sentences from all 2,132 records; line 1 holds the golden file's sha256). The script stops if a golden utterance lies outside every sentence. Two runs gave the same bytes (sha256 `48a73e71…647c`). From the repo root (PowerShell): `docker run --rm -v "${PWD}:/repo" --entrypoint python war2aty-speech-golden /repo/supabase/tools/speech_golden/generate_sentences.py`.
  - **Tests:** `supabase/tests/unit/speech-sentences.test.ts`: the fixture matches the committed golden; `sentences(finished(foldDigits(text)))` and `cleanText` give **0 mismatches** on every record and sentence (108 texts have digits folded, 508 get a final stop, 746 split into more than one sentence, 157 sentences are changed by `cleanText`); 15 edge cases with values taken from the Python reference (Python-only whitespace, Arabic and English abbreviations, a lone mark, the Arabic comma, U+FEFF, Persian digits around a held separator). Full backend suite: 1077 passed, 0 failed, 73 ignored.
  - **For later tasks:** (1) `deno fmt` rewrites `\uXXXX` escapes in string literals into the characters themselves, which made the held separators invisible; invisible code points are written with `String.fromCodePoint`. (2) `infer.shorter` is not ported: it needs the token count, so it goes with the utterance loop in T11. (3) T11's `runs` turns `HELD_NUMBER_SEPARATOR` back into `. , :`.
- [ ] **T06** `normalize` (951 lines): numbers, dates, times, amounts, phones, units → Egyptian words. Split into T06a–T06e (2026-12-11): `normalize` also needs `latin.py` (415 lines, its own rule-based English → IPA and the `ARABIC_LOANS` table; it does not use `dizione`), `variants.VARIANTS` (229 lines of data) and `gender.FEMALE_NAMES` (one list inside `gender.py`), and one session cannot hold all of it.
  - [x] **T06a** `numbers.ts` = `arz_frontend/numbers.py` (211 lines): `cardinal`, `construct`, `digits`, `withArticle`, `clock`, `meridiem`, `fraction`, `decimal`, and the tables. Oracle: a fixture of the reference's own outputs over every input range the tables cover.
    - **Code:** `supabase/functions/_shared/speech/numbers.ts`. Exports only what other modules of the reference use (`CONSTRUCT`, `WA`, `HOUR`, `ORDINALS`, `DECIMAL_FRACTION` and the eight functions); `ORDINALS_F` is never read anywhere in the reference, so it is not ported. `FRACTIONS` stays private until T06d needs the `(a, b) in N.FRACTIONS` check.
    - **Oracle:** `supabase/tools/speech_golden/generate_numbers.py` (same image, `--entrypoint python`) → `supabase/tests/fixtures/speech/numbers.json.gz` (243 KB, seed `20261211`): `cardinal` over −100…20,000 plus 3,000 seeded samples and every power-of-ten edge up to 10¹³ (23,175), `construct` over 0…20,000, `clock` over every hour 0–24 × minute, `meridiem` over every hour × am/pm, `fraction` over 0…40 × 0…40, `decimal` over 7 whole parts × 123 fraction strings (leading/trailing zeros, 3–5 digits), `withArticle` over every number word × every article/clitic IPA in `normalize`, and 207 digit strings. Two runs gave the same bytes (sha256 `97cff1da…137a`). PowerShell: `docker run --rm -v "${PWD}:/repo" --entrypoint python war2aty-speech-golden /repo/supabase/tools/speech_golden/generate_numbers.py`.
    - **Tests:** `supabase/tests/unit/speech-numbers.test.ts`: **0 mismatches** on all eight functions (about 50,000 cases). Full backend suite: 1087 passed, 0 failed, 73 ignored.
    - **For T06d:** Python's `digits` keeps any `str.isdigit()` character and `\d` is Unicode `Nd`; the port's `digits` takes ASCII `0–9` only, and JS `\d` is ASCII. After `_unicode` folds Arabic-Indic and Persian digits and strips most other scripts this should not matter, but T06d must confirm it on the corpus (and `int("²")` raises in Python, so a superscript digit reaching `digits` would crash the reference).
  - [x] **T06b** `latin.ts` = `arz_frontend/latin.py`: `latinToIpa`, `spell`, `englishToIpa`, `LOANS`, `ARABIC_LOANS`. Oracle: every Latin token and Arabic-script loan the golden corpus feeds it, plus the tables' own keys.
    - **Code:** `supabase/functions/_shared/speech/latin.ts`. Exports `latinToIpa`, `spell`, `englishToIpa`, `LOANS` and `ARABIC_LOANS` (`LETTER_NAMES` and `DIGIT_NAMES` stay private). The four tables are `ReadonlyMap`s emitted from the reference module itself, not copied by hand, so Python's repeated keys (`laptop`, `تيك توك`) keep the first position with the last value, and no key can match an `Object.prototype` name. `python-text.ts` gains `isPythonAlpha`, `isPythonDigit`, `isPythonUpper`, `isPythonLower` and `pythonInt`, checked over every code point against the reference image. They match except for code points that Unicode assigned after 15.0 (Python 3.12 knows 15.0; Deno's ICU is newer), which cannot appear in real text. `isPythonDigit` is `\p{Nd}` plus the 20 ranges Python also counts as digits (superscripts, circled digits…). `pythonInt` reads any `Nd` digit, using the Unicode rule that `Nd` digits come in runs of ten, and throws on the rest like `int()`. `latinToIpa` throws `RangeError` wherever the reference raises: `a-²` reaches `int("²")`, and a non-ASCII `Nd` digit after letters reaches `DIGIT_NAMES[p]`.
    - **What the corpus really feeds it:** only **2 tokens** (`even`, `we`). `tiny_voca.text.runs` sends every word matching its `_LATIN_TOKEN` (`^[A-Za-z][A-Za-z0-9']*$|^[0-9]+[A-Za-z]…`) to dizione as an English run (T07). `latin_to_ipa` is reached only by Latin glued to Arabic script inside one word, and by e-mail/URL parts through `_url_ipa`. A Latin word with `.`/`@` and no Arabic letter is skipped by `runs` altogether. So the oracle is mostly synthetic, as planned for the tables' keys.
    - **Oracle:** `supabase/tools/speech_golden/generate_latin.py` (same image, `--entrypoint python`) → `supabase/tests/fixtures/speech/latin.json.gz` (443 KB, seed `20261211`, line 1 meta holds the golden sha256). It holds the four tables as ordered entries, plus four case sets. (1) `latin_to_ipa` on the 2 tokens recorded by wrapping it while `tiny_voca.text.phonemize` reads every golden utterance and every sentence of every golden text. (2) 30,286 more tokens: every `normalize._LATIN_TOKEN` in the golden texts, every table key in 5 case forms plain and stretched, 5 case forms of every 4th word of a 20,000-word seeded sample of `/model/phonemizer/lexicon.tsv`, 8,000 seeded random tokens (case mixes, digits, `' ’ & -` joints, stretched letters), and about 100 hand-picked edge cases (hyphen + number, Unicode letters and digits, Kelvin sign, ligature). (3) `english_to_ipa` on the 20,000 lexicon words plus spelling-rule words (20,110). (4) `spell` on 232 inputs. One token raises in the reference (`a-²`) and is recorded as raising. Two runs gave the same bytes (sha256 `0601c91a…83ad`). PowerShell: `docker run --rm -v "${PWD}:/repo" --entrypoint python war2aty-speech-golden /repo/supabase/tools/speech_golden/generate_latin.py` (~5 min).
    - **Tests:** `supabase/tests/unit/speech-latin.test.ts`: the tables equal the reference's entries in order; **0 mismatches** on all four case sets; the raising token throws; two readable examples (`COVID-19`, `OKKK`/`WWW`). Full backend suite: 1097 passed, 0 failed, 73 ignored.
    - **For T06c/T06e:** `ARABIC_LOANS` is only a lookup table here; `_loan` (prefixes, two-word keys, the `len(stem) <= 3` guard) is T06e. `_url_ipa` (T06c) is the other caller of `latinToIpa`. `isPythonDigit`/`pythonInt` are ready for T06d's Unicode `\d` and `int()` (see T06a's note).
  - [x] **T06c** `normalize` passes 1–6 and 8–11 (`_prepare` without `_numbers`): unicode fold, scripts, citations, quotes, URLs/e-mails, Latin units and currencies, tatweel, Latin slots, abbreviations and titles (with `FEMALE_NAMES` moved into a data module T09 reuses), symbols, elongation, particles, letter names.
    - **Code:** `supabase/functions/_shared/speech/prepare.ts` splits `_prepare` at the numbers pass: `prepareBeforeNumbers(text)` (passes 1–6 and `_fixed_abbreviations`) and `prepareAfterNumbers(prepared)` (`_abbreviations`, then passes 9–11 and the final whitespace collapse). T06e composes `after(numbers(before(text)))`. `Slots` mirrors `_Slots.add` (one index shared by Latin and number slots, `E100`/`E800` bases, the same overflow error). `names.ts` holds `FEMALE_NAMES` with the reference's `_variants` spelling rule (ة/ه, ى/ي, أإآ/ا), its word list copied out of `gender.py` by a script, not by hand; T09 exports the rule when it needs `MALE_NAMES`.
    - **Only `latin="translit"` is ported.** `tiny_voca` builds `EgyptianG2P()` with no arguments, which is `translit`; `drop` and `espeak` are never used at inference, so the stats keep three fields (`latin_dropped` is always 0, and the test checks that on every case).
    - **Python regex semantics kept:** `\s` is `PYTHON_WHITESPACE`, `\d` is `\p{Nd}`, `\w` is `[\p{L}\p{N}_]`, every pattern has the `u` flag. Under `re.IGNORECASE` Python also matches `İ` and `ı` with `i` (CPython's case-fix table) where JS `/iu` does not, so the ignore-case patterns spell `[A-Za-zİı]` and `assoc[iİı]ated`; `ſ` and the Kelvin sign already fold the same way in both. `float()`, `int()` and `str(int(x))` in `kilo` read any `Nd` digit and give exact big integers (`BigInt`), and infinity throws like Python's `OverflowError`. `_GULF_WORD` on `ſar` throws like the reference's `KeyError`.
    - **`digits` in `numbers.ts` now matches Python** (T06a's note): any `str.isdigit()` character through `isPythonDigit`, read with `pythonInt`, so `²` throws as `int("²")` does. T06c reaches it through `_url_ipa` and the `OTP`/`PIN`/`code` cue.
    - **Oracle:** `supabase/tools/speech_golden/generate_prepare.py` (same image, `--entrypoint python`) → `supabase/tests/fixtures/speech/prepare.json.gz` (872 KB, seed `20261211`, line-1 meta holds the golden sha256; two runs gave the same bytes, sha256 `39a72e2b…099a`). It wraps the real `_numbers` and records, per text, what `_numbers` receives (text + slot count), what it returns (text + slot count) and what `_prepare` returns (text, stats, every slot). So the "before" half is checked against the reference's own input to `_numbers`, and the "after" half is run on the reference's own `_numbers` output, with real number slots and number words, without T06d. **T06d reuses this fixture:** `before` → `numbers` is exactly `_numbers`'s input and output. Cases: (1) all 8,618 texts `_prepare` receives while `tiny_voca.text.phonemize` reads every golden utterance and sentence; (2) 9,036 more: each golden text whole, `د. <name>` for every female name, every title × names, every letter name and particle with and without marks, every fold-table key, every presentation form (FB50–FDFF, FE70–FEFF), each foreign-script range edge, ~150 hand-picked edge texts, and 6,000 seeded random mixes of ~400 fragments (URLs, e-mails, currencies, units, times, ordinals, emoticons, tatweel, quotes, bidi marks, stretched words, laughter…). 75 synthetic texts raise in the reference, all before `_numbers` (`KeyError` on `ſar`, `OverflowError` on a 400-digit `k`, `ValueError` on `²` in a URL), and the port throws on each. PowerShell: `docker run --rm -v "${PWD}:/repo" --entrypoint python war2aty-speech-golden /repo/supabase/tools/speech_golden/generate_prepare.py` (~5 min).
    - **Tests:** `supabase/tests/unit/speech-prepare.test.ts`: the fixture matches the committed golden; `FEMALE_NAMES` equals the reference's set; **0 mismatches** on both halves for every corpus and synthetic text (text, every slot field, stats); every raising text throws; two readable examples (a title before a female name, an e-mail slot). Full backend suite: 1105 passed, 0 failed, 73 ignored.
    - **For T06d:** (1) `ordinalIpa` throws `RangeError` past `Number.MAX_SAFE_INTEGER` where the reference reads any size (`cardinal` takes a `number`); no synthetic ordinal is that long. `_numbers` meets the same question on its integers, so T06d decides between `bigint` in `cardinal` and a documented throw. (2) The constants `AR`, `HARAKAT`, `SLOT`, `CLAUSE_PUNCT`, `WS`, `D` are private to `prepare.ts`; T06d exports what it needs.
  - [x] **T06d** pass 7, `_numbers`: operators, dates, phones/cards/hotlines/cues, times and ص/م, scores, fractions, thousands, scaled decimals, money, decimals, percent, degrees, ranges, negatives, long digit runs, year suffix, units, ال+N, clitic+N, construct numerals.
    - **Code:** `supabase/functions/_shared/speech/read-numbers.ts`, `readNumbers(text, slots)` = `_numbers(text, slots)`, every sub-pass in the reference's order. T06e composes `prepareAfterNumbers` over `readNumbers(before.text, before.slots)`. It exports `NO_CONSTRUCT`, `UNIT_NOUNS`, `DATE_BEFORE` and `LABEL_BEFORE` (their words were printed from the reference module by a script, not typed, and the test checks them against the fixture). `prepare.ts` now exports `AR`, `HARAKAT`, `SLOT`, `WS`, `D`, `WORD`, `DECIMAL_MARK` and `pattern`; `numbers.ts` exports `FRACTIONS` for the `(a, b) in N.FRACTIONS` check. The `start < pos` skip in the reference's last loop is dead code: the word it skips past holds no digit. So it is not ported.
    - **Big integers: `bigint`, not a throw.** `cardinal` takes `number | bigint` and does its arithmetic in `bigint`, so it reads any size the way Python does (`10**400`, `1,000,000,000,000,000,000,000`). `python-text.ts` gains `pythonBigInt` (Python `int()` on any `Nd` digits, exact), and `pythonInt` is now `Number(pythonBigInt(…))`. Every unbounded `\d+` in `_numbers` (thousands, scaled and money wholes, decimals, degrees, ranges, long runs, `ال`/clitic + N, the last loop) and `decimal`'s whole part read through it; the bounded ones (`\d{1,4}`) keep `pythonInt`. The `ordinalIpa` throw T06c added past `MAX_SAFE_INTEGER` is gone for the same reason. Why: a throw would fail the reading of a whole page over one odd number, and `bigint` costs almost nothing here. Scaled decimals still go through a `float` like the reference: `float('9'*400 + '.1') * 10**6` is infinity, and the port throws `RangeError` where `round(inf)` raises `OverflowError`. The other raise is `_Slots.add` past 3,840 number slots.
    - **Oracle:** two fixtures. (1) T06c's `prepare.json.gz` as planned: each case's `before` (+ its slots) goes into `readNumbers` and must give `numbers` (+ its slots), 8,618 corpus and 9,036 synthetic texts. That covered 92% of the lines but never reached a date, a card number, the `أيام` plural or most scaled-decimal branches, so (2) `supabase/tools/speech_golden/generate_read_numbers.py` (same image, `--entrypoint python`) → `supabase/tests/fixtures/speech/read_numbers.json.gz` (445 KB, seed `20261211`, 7,618 cases, 2 raising; two runs gave the same bytes, sha256 `194e19ce…7164`). It calls the real `_numbers` on a fresh `_Slots` and records the output and every slot, plus the four word lists. Cases: 35 templates × 40 seeded rounds (one per sub-pass and per context word set: cues, call verbs, date/label words, score/hours context, every noun in the tables, ص/م spellings, units, number slots before units and `%`), ~10% of them with the digits swapped into Arabic-Indic, Persian, Devanagari, full-width or math-bold (non-BMP) digits, 6,000 seeded mixes of those texts with context words, ~150 hand-picked edges (400-digit numbers, a 400-digit scaled decimal, a 4,000-number text…). PowerShell: `docker run --rm -v "${PWD}:/repo" --entrypoint python war2aty-speech-golden /repo/supabase/tools/speech_golden/generate_read_numbers.py`.
    - **Tests:** `supabase/tests/unit/speech-read-numbers.test.ts`: **0 mismatches** on all three case sets (text and every slot field); the word lists equal the reference's; both raising texts throw. Line coverage of `read-numbers.ts` 100% except `glue`'s empty-list branch, which `_numbers` never reaches and `analyse` (T06e) does. Full backend suite: 1110 passed, 0 failed, 73 ignored.
    - **For T06e:** `glue`, `ARTICLE_IPA` and `CLITIC_IPA` live in `read-numbers.ts`, private; `analyse` uses all three (`normalize.py` 860–883), so T06e exports them. `bare` is private there too.
  - [ ] **T06e** `_units`, the clause split, `VARIANTS`, `PHRASES`, `_loan` and `analyse`. Oracle: the `analyse` inputs and outputs recorded while the reference runs the golden corpus (`pipeline._run` calls `analyse(t, latin)` once per phrase, so the generator wraps it), every `Unit` field compared. T06 is done at 0 mismatches here.
- [ ] **T07** English runs: `dizione` normalize/convert/engine + the CMUdict lexicon + its 95-line GRU G2P (weights from `g2p.npz` re-exported to a compact binary).
- [ ] **T08** Egyptian lexicon, variants, homographs (`lexicon`, `variants`, `homographs`).
- [ ] **T09** Gender of address (`gender`, 1,448 lines, mostly data tables).
- [ ] **T10** Sandhi and post-processing (`sandhi`, `postprocess`), and the `الـ` + English article rule.
- [ ] **T11** `pipeline` + `tiny_voca/text` tokenization → `{tokens, stress}` per sentence. Full golden corpus at 0 mismatches.
- [ ] **T12** Contract: the `speech` shape (per card: sentences of `tokens`/`stress`), versioned, in `docs/API_CONTRACT.md`, returned by `speech-tokens` (D5).
- [ ] **T13** The `speech-tokens` endpoint (D5), auth and quota like the rest, no text or phonemes in any log. Integration test against the local stack; CPU measured on staging for the longest allowed page.
- [ ] **T14** Deploy to staging; production stays dark.

### Phase C — synthesis on the phone (domain/data, no UI)

- [ ] **T15** `flutter_onnxruntime` 1.10.0 added with justification (latest stable, maintained); R8 keep rule; the Kotlin-incremental workaround only if this machine still needs it.
- [ ] **T16** Domain: `SpeechSynthesizer` interface + `SynthesizedSentence` (samples, per-token durations); `Result` errors as `AppFailure`.
- [ ] **T17** Data: ONNX implementation, 2 threads, session created once, model from the app's assets (D6).
- [ ] **T18** Card spans from durations (replaces transcript alignment for this engine); exact by construction.
- [ ] **T19** `ReadPaperAloud` on the new engine: sentence by sentence, first sentence playing while the next is synthesized; cancellation and pause as today.
- [ ] **T20** Replay re-synthesizes from the saved phonemes (D7); papers saved before F42 keep their audio file.
- [ ] **T21** Fallback to the device TTS with the existing announcement (D8).
- [ ] **T22** The voice preference: domain + storage (no UI yet), default as chosen with the design (§"Still open").

### Phase D — the fixed lines

- [ ] **T23** A tool that voices every line of [`F37-voice-lines.md`](F37-voice-lines.md) in both voices through the Python reference (the owner runs it or it runs in Docker here); assets per voice.
- [ ] **T24** The fixed-line player picks the asset of the chosen voice. Retires T52d's clipped «دوس».

### Phase E — UI (needs the voice-picker design, §"Still open")

- [ ] **T25** Voice picker in settings. First three completely different designs, the owner picks one (§"Still open"); then the UI, with a preview of each voice, per the picked design; RTL, Large Text, the four states. Speed through the model's `speed` input (D10). The old device-TTS speed and voice-preview rows leave Settings in the same task; one speed row stays, on the result screen's store (D12).
- [ ] **T26** Result screen: highlight follows the exact spans; nothing else changes visually.

### Phase F — Gemini Live leaves (D9)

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
| The 20 MB bundle limit (dictionary 16.3 MB gzip + English data) | T03 first; xz or brotli; the separate `speech-tokens` endpoint (D5) |
| The TS port drifts from Python | golden parity at every stage (T01, T05–T11); the Python reference stays runnable in Docker |
| Cold start on every request (~0.3 s seen on staging) | acceptable for a page; measured again in T13 |
| App size +55 MB | T33 |
| Upstream model or fork disappears | pin the revision; keep copies of the weights, the ONNX file and the fork source with the project's assets |
| GPL code leaks into the app | D3; T34 checks the APK |
| Voice quality on unusual text | the golden corpus grows with every case the device pass finds |

## Definition of done

36 / 36 ticked with findings inline; golden parity at 0 mismatches; the full gate green with counters read; T36 passed on the device; Gemini Live gone (D9); one PR into `develop`.
