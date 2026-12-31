# F50 · Two spoken lines removed, and no tashkeel on the screens

- **Status:** done, merged into `develop` (PR #55, 2026-12-29).
- **Branch:** `feature/quiet-guidance`, cut from `feature/explain-providers` (F48), and merged after it.
- **Asked by the owner:** 2026-12-29, before F49.

## Tasks

- [x] **T01** The crop page and the waiting page say nothing. The moving voice marks beside their words are gone too; the words and the button stay.
- [x] **T02** No Arabic word shown on a screen carries tashkeel.
- [x] **T03** The film's pictures of these pages, taken again.

## Notes

- **T01.** `crop_continue` and `waiting_reading` left the enum, the table in [F37-voice-lines.md](F37-voice-lines.md) and the assets. The counter of the first two explained papers (F42 · D21) had no other use and left with them; the old `explained_papers_count` row on existing phones is not read by anything. The result page now opens as soon as the explanation arrives: it used to wait for the line to end.
- **T01, trap.** The waiting page can open with no job to join. That failure has to reach the page after the page starts listening, so it comes through the same stream as a real result. Emitting it in the constructor leaves the user on the waiting page.
- **T02.** Shadda and tanween are both tashkeel: «جدا», «صباحا», «مساء». The iOS camera prompt is included. Two tests keep it this way.
- **T02, what keeps its tashkeel:** everything that is spoken, because it changes the pronunciation: the fixed lines, the sentence before each card, and nine labels that are never drawn and are only heard through a screen reader (`_heardOnlyThroughScreenReaders` in `app_strings_test.dart`). The explanation itself is one text for the screen and the voice, so it is left as the model writes it.
- **T03.** Eight pictures changed. The waiting page is shorter without its mark, so its paper sits 29 points lower in the film. `approved.mp4` and the stills in `docs/design/F43-film` are the record of what was approved and were not changed.
