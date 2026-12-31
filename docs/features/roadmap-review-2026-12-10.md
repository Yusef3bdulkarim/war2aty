# Roadmap review after F39+F40 (2026-12-10)

Written for the owner before any task after F39+F40 starts, so nothing is built and then cancelled. Sources: F34's "Amendments" table (F35–F44), the F42 plan on `spike/tiny-voca-egyptian-tts` (`docs/features/F42-on-device-egyptian-voice.md`), the F39+F40 task file, the code on `feature/capture-and-result` (`687b50a`, PR #46 open).

## Where things stand

| Item | State |
|---|---|
| F35–F38 | merged into `develop` |
| F39+F40 | PR #46 → `develop`, open; build not releasable before F41 |
| F42 (Egyptian voice, tiny-voca) | plan written, 0 / 36; only the voice-picker design + default voice are open (blocks T25 only); branch to be cut after #46 merges |
| F41 (Home + مستنداتي) | no task file yet |
| F43 (video, «؟» clips, splash) | no task file yet |
| F44 (release 1.1.0) | no task file yet |
| Privacy copy | rewritten once at the very end (owner, 2026-12-10); not touched per feature |

## Conflicts found

1. **Two features called F42.** F34's table says F42 = Share from WhatsApp; the voice plan is also F42, and the F39+F40 file already says "F42 replaces Live". The voice keeps F42; Share from WhatsApp needs a new number (proposal: F45).
2. **F41 before F42 would build the list's play button twice.** F34 gives every row in مستنداتي a play button that plays the saved explanation, and makes the paper details screen "the Result screen, audio from storage". F42 D7 changes how that works: no audio file for new papers; replay re-synthesizes from saved phonemes. Built first, F41's play-in-list sits on today's Live audio path (`ReplaySavedAudio` + encrypted player), which F42-T20/T28 rewrite or delete. **Proposal: F42 first, then F41.** Cost: the build stays unreleasable longer (only F41 makes papers visible after leaving the result screen).
3. **Settings is touched by three hands.** Settings still has the old device-TTS speed + voice preview (`SettingsState.defaultReadingSpeed`, `defaultReadingVoice`, `voicePreviewPlaying`) from the old reader. F41 removes the old reader with the legacy مستنداتي (`audio_reader`, `document_details_screen`, `AudioReaderCubit`); F42-T25 adds the new voice picker; F39+F40 put one shared speed store on the result screen. Decide once, in F42's plan, what Settings keeps (proposal: the voice picker + one speed, nothing from the old reader), so F41 deletes the old rows and F42 adds the new ones without either redoing the other.
4. **F43 must come after F42.** The video narration and the «؟» clips speak; if they are voiced before F42 they are in a voice the app no longer uses. F42-T23 already re-voices the fixed lines in both voices, and the clips should use the same tool.
5. **Two small explain/result defects have no home:** the card shows «٣ بالليل» for 15:00 (`paperAppointmentTime`), and an hour inside `date.text` is not checked when grounding drops `time`. Proposal: one small task at the start of F41, which reuses the result screen as the details screen.
6. **Stale PR #42** (`feature/voice-spine` → `main`, open since 2026-11-14). F37 already reached `develop` through #43. Proposal: close it without merging.

## Things that are already settled — do not reopen

- D1–D19 of F39+F40; D1–D10 of F42 (tiny-voca as published, both voices, phonemes on our server, Live removed, replay from phonemes, device TTS fallback with announcement, model speed input).
- Live-only defects (run-4 card skip, T52c, T52d) are F42's, not separate tasks.
- Old server functions (`ocr-document`, `analyze-document`) stay deployed while 1.0.x is in the field; `keptForOldBuilds` keeps their error codes.

## What F44 (release) will have to collect

- Production: deploy `explain-document` and F42's `speech-tokens`, flip `explain_enabled`, set `GEMINI_OCR_MODELS` on staging + production, remove `live-token` (F42-T29).
- The privacy rewrite (app text, privacy policy page, Play Data safety form): the image goes to the reading service, the page text to the explanation service and to our own server for phonemes, nothing read offline.
- App size: +~55 MB from the model and ONNX Runtime until F42-T33 shrinks it.
- `PcmPlayer.kt` disappears with Live in F42-T28; the 687b50a change to it was never compiled and does not need to be once Live is gone.

## Proposed order

1. Owner merges PR #46.
2. F42 on a new branch from `develop` (bring the plan file over from the spike branch), Phase A first (server, no UI).
3. F41 (with the two small result fixes first).
4. F45 Share from WhatsApp (small, independent; can slot anywhere after #46).
5. F43, then F44 with the privacy rewrite.

## Owner's answers (2026-12-10)

All six proposals accepted. PR #46 merged into `develop` (`908a8c7`); PR #42 closed without merging; F42 cut as `feature/on-device-voice` from `develop`. Share from WhatsApp is F45. The decisions are written into the F42 plan as D11–D14, including who touches Settings (F42-T25 does the whole change, F41 does not touch it).
