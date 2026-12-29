# F49 · A shorter Settings page

- **Status:** in progress.
- **Branch:** `feature/settings-trim`, cut from `develop` (d91406f).
- **Asked by the owner:** 2026-12-28. The drawing was shown and agreed on 2026-12-29: https://claude.ai/artifact/3ws2DdktRiTsUrnwuCXHn4

From 19 rows in 7 sections to 8 rows: the two voices and the reading speed, the text size, support, privacy policy and terms, and «حذف كل بيانات التطبيق» in a card of its own. A ninth row, «التنبيهات مقفولة», shows only while notifications are off.

## Decisions

- **Arabic for everyone.** The language row goes, and the app does not follow the phone's language: the explanation and the voice are Egyptian Arabic whatever the phone says, so an English phone would get English buttons around Arabic content, with no way to change it.
- **High contrast goes.** A phone that had it on returns to the normal colours.
- **The lock screen always hides the note.** The setting goes, its private default stays for everyone, including those who had turned it off.
- **The notifications row is the one permission row that stays**, because it was the only way inside the app to turn notifications back on once Android or iOS stops asking. The camera page has its own «افتح الإعدادات» button.

## Tasks

- [x] **T01** Arabic for everyone: no language setting, and a saved English choice is ignored.
- [ ] **T02** High contrast is removed: the row, the palette, the theme and the stored choice.
- [ ] **T03** Reminder notifications never show the note.
- [ ] **T04** The page as drawn: the sections, the notifications row, the delete card, and sheets that open over the bottom bar.

## Notes
