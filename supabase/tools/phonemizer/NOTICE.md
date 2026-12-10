# Phonemizer build: license notice

These files are built from the espeak-ng fork that ships inside [`oddadmix/tiny-voca-neural-egyptian-code-switching`](https://huggingface.co/oddadmix/tiny-voca-neural-egyptian-code-switching) as `espeak-ng-arz.tar.gz`.

- **License:** eSpeak NG is released under the **GNU General Public License, version 3 or later** (`COPYING`, copied unchanged from the fork). `phonemizer.mjs`, `phonemizer.wasm` and the files under `espeak-ng-data/` are built from it and carry the same license. `phonemizer.c`, our entry point linked against the fork, is released under the same terms.
- **Source:** the fork's complete source is `espeak-ng-arz.tar.gz` at the model revision and sha256 recorded in `BUILD.txt`. The rest of the corresponding source is `supabase/tools/phonemizer/` in this repository: `phonemizer.c` and the `Dockerfile` that builds everything from that archive.
- **Where it runs:** on our server only, inside the `speech-tokens` Edge Function. None of these files is ever placed in the mobile app.
- **Rebuild:** see the F42 task file, T02.
