# Spike: on-device Egyptian TTS with tiny-voca

Branch `spike/tiny-voca-egyptian-tts`, started 2026-12-10. Goal: replace Gemini Live (skips and improvises cards, depends on a free-tier quota) with a voice that runs on the phone, has no external limit and costs nothing. Background research: `reports/بدائل الصوت المصري بدون حدود.md` (not committed).

Model: [oddadmix/tiny-voca-neural-egyptian-code-switching](https://huggingface.co/oddadmix/tiny-voca-neural-egyptian-code-switching), 5.73M parameters, Apache-2.0 weights, two voices (`arzcs_male` = 0, `arzcs_female` = 1). The model files are not in the repo; download them from Hugging Face.

## Owner decisions

- Use the model as is; the training-data source is not to be asked about.
- Ship both voices, chosen by the user in settings (reverses F37's single voice).
- The voice and Egyptian pronunciation were approved by ear on the model's own samples and on the 60 files below.

## Step 1–2: listening test on the PC

`Dockerfile` builds the GPL espeak-ng fork the front end needs (Linux only), `generate.py` speaks `sentences.txt` (30 app-like lines) in both voices with PyTorch.

- **Arabic-Indic digits are silently dropped** by the front end: «ادفع ٧٥٠ جنيه قبل ٢٥ نوفمبر ٢٠٢٦» became «ادفع جنيه قبل نوفمبر». ASCII digits are read in correct Egyptian («سبعمية وخمسين جنيه», «خمسة وعشرين نوفمبر ألفين وستة وعشرين», `4:30` → «أربعة ونص», phone numbers digit by digit). Every text must have its digits folded to ASCII before it reaches the front end.
- `29/5/2000` is read «تسعة وعشرين خمسة ألفين»; «الرقم» is read with a standard-Arabic ق.
- 267.4 s of audio in 5.4 s on one PC thread (RTF 0.020).

## Step 3a: ONNX on the PC

`onnx_bench.py` runs `tiny-voca-neural-egyptian-fp32.onnx` (inputs `tokens`, `stress` int64 `[1, N]`, `voice` int64 `[1]`, `speed` float `[1]`; outputs `audio` float `[1, S]` at 24 kHz and `durations` int64 `[1, N]` in frames of 256 samples) and writes the phonemized tokens to `bench_app/assets/utterances.json`. Same total audio as PyTorch (267.4 s), RTF 0.024 on one thread. The per-token durations give exact timing for every card.

## Step 3b: ONNX on the Realme 6 (RMX2001, Helio G90T, Android 11)

`bench_app/` is a standalone Flutter app (`flutter_onnxruntime` 1.10.0, ONNX Runtime Android 1.28.0) that runs the 60 utterances from the pre-computed tokens. Release build, arm64.

| intra-op threads | RTF | first sentence | model load | max RSS |
|---|---|---|---|---|
| 1 | 0.072 | 359–366 ms | 572 ms | 292–294 MB |
| **2** | **0.042** | **203–215 ms** | 497 ms | 299–349 MB |
| 4 | 0.049–0.050 | 204–208 ms | 505–518 ms | 333–349 MB |

- Two threads is the fastest: about 24× faster than real time; a 45 s page needs about 2 s of compute, and the first sentence is ready in about 0.2 s.
- Process RSS before loading was about 182–202 MB (Flutter alone), so the model adds roughly 100–150 MB at peak.
- The phone's audio for sentence 2 is identical to the PC's (correlation 1.0).
- Timings include the plugin's method-channel copies, so the engine itself is a little faster.
- Release builds need `-keep class ai.onnxruntime.** { *; }` (R8 renames the classes the JNI looks up and the app aborts on the first `run`).
- The Kotlin compiler on this machine needs `kotlin.incremental=false` (project on F:, pub cache on C:).

### Size

APK entries: `libonnxruntime.so` 28.6 MB (arm64; x86_64 and armeabi-v7a copies also bundled, dropped by App Bundle splits), model 24.9 MB compressed. About 55 MB added per device. Not yet tried: a reduced ONNX Runtime build with only this model's operators, an fp16 model, downloading the model after install.

## Open: the front end

The model needs phonemes. Today they come from `arz_frontend` (Python: normalization, Egyptian lexicon, homographs, gender) driving a GPL-3.0 fork of espeak-ng (C) with a Cairene voice, plus `dizione` (Python) for English words. None of this runs on the phone yet; the bench used tokens computed on the PC. Choosing where and how the front end runs (port to Dart, run it on the server, or compile the espeak fork for Android/iOS) is the next decision, together with the GPL question.
