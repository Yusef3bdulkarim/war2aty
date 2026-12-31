# Speech golden fixtures

`golden.jsonl.gz` is test data for the F42 speech front end. It is never bundled into the app or into an Edge Function.

- **Produced by** `supabase/tools/speech_golden/` (Docker), running the Python reference front end of [`oddadmix/tiny-voca-neural-egyptian-code-switching`](https://huggingface.co/oddadmix/tiny-voca-neural-egyptian-code-switching) at revision `608ae27657690b44f18559a44f68b743e7c5604e`. The first line of the file records the revision, the front-end fingerprint and the library versions used.
- **Inputs:** the fixed voice lines of `docs/features/F37-voice-lines.md`, the 30 app-like lines and the hand-written cases beside the tool, and the first 2,000 rows (`raw` column) of `egyptian-tts/arz_100k.jsonl.gz`.
- **Licenses:** the front-end code is Apache-2.0 (`tiny_voca`, `dizione`) and its CMUdict data carries its own license (`phonemizer/LICENSE.cmudict` in the model repository). `arz_100k.jsonl.gz` and the phonemes come from the model's espeak-ng fork, distributed under **GPL-3.0** inside `espeak-ng-arz.tar.gz` in the same repository; its source is available there at the revision above.
- **Regenerate:** see the F42 task file, T01.

## Phonemizer word set

`phonemizer_words.txt` holds the 3,251 words the Python front end sent to espeak during the F42 spike (the 30 app lines and the first 300 corpus sentences), one per line, 111 of them in espeak's `[[...]]` notation. `phonemizer_native.txt` holds, line for line, what the fork's native build gives for each (`-xq --ipa -v arz`). They are test data for the WebAssembly phonemizer (`supabase/tools/phonemizer/`), which must reproduce `phonemizer_native.txt` exactly; the phonemes come from the same GPL-3.0 fork.

## Sentence stage

`sentences.jsonl.gz` holds, line for line with the records of `golden.jsonl.gz`, what the Python reference does before phonemizing: `sentences` = `infer.sentences(infer.finished(text))` with Arabic-Indic digits folded, and `clean` = `tiny_voca.text.normalize` of each sentence. Line 1 records the sha256 of the `golden.jsonl.gz` it was made from. Produced by `supabase/tools/speech_golden/generate_sentences.py` in the same image (see the F42 task file, T05); same sources and licenses as the golden file.
