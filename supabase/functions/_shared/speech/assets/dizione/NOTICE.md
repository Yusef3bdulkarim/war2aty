# English front end data: license notice

These files come from `dizione`, the English front end that ships inside [`oddadmix/tiny-voca-neural-egyptian-code-switching`](https://huggingface.co/oddadmix/tiny-voca-neural-egyptian-code-switching) at revision `608ae27657690b44f18559a44f68b743e7c5604e`.

- **License:** `dizione` is released under the **Apache License, Version 2.0** (`LICENSE`, copied unchanged from the package).
- `g2p.bin` holds the weights of `dizione`'s unknown-word model (`phonemizer/g2p.npz` and `g2p.json`), re-written unchanged as float32 by `supabase/tools/speech_golden/export_g2p.py`.
- `lexicon.tsv.br` is `dizione`'s built dictionary (`phonemizer/lexicon.tsv`, 124,926 words, already in IPA), brotli-compressed unchanged (quality 11, window 24) by `supabase/tools/speech_golden/export_dizione.py` and `compress_lexicon.ts`. It is built from the **CMU Pronouncing Dictionary**, whose BSD-style license is in `LICENSE.cmudict` (copied unchanged from the model repository).
- `align.json` is `dizione`'s letter-to-phoneme alignment table (`phonemizer/align.json`), copied unchanged by the same script. `supabase/functions/_shared/speech/dizione-tables.ts` holds `dizione`'s exception, letter-name and function-word tables, printed from the package's own `tables` module by that script.
