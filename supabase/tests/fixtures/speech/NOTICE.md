# Speech golden fixtures

`golden.jsonl.gz` is test data for the F42 speech front end. It is never bundled into the app or into an Edge Function.

- **Produced by** `supabase/tools/speech_golden/` (Docker), running the Python reference front end of [`oddadmix/tiny-voca-neural-egyptian-code-switching`](https://huggingface.co/oddadmix/tiny-voca-neural-egyptian-code-switching) at revision `608ae27657690b44f18559a44f68b743e7c5604e`. The first line of the file records the revision, the front-end fingerprint and the library versions used.
- **Inputs:** the fixed voice lines of `docs/features/F37-voice-lines.md`, the 30 app-like lines and the hand-written cases beside the tool, and the first 2,000 rows (`raw` column) of `egyptian-tts/arz_100k.jsonl.gz`.
- **Licenses:** the front-end code is Apache-2.0 (`tiny_voca`, `dizione`) and its CMUdict data carries its own license (`phonemizer/LICENSE.cmudict` in the model repository). `arz_100k.jsonl.gz` and the phonemes come from the model's espeak-ng fork, distributed under **GPL-3.0** inside `espeak-ng-arz.tar.gz` in the same repository; its source is available there at the revision above.
- **Regenerate:** see the F42 task file, T01.
