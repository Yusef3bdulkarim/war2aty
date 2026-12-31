# F49 · A shorter Settings page

- **Status:** built, 5 of 5. Tried and accepted by the owner on the RMX2001 on 2026-12-29. Merged into `develop` (PR #57).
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
- [x] **T02** High contrast is removed: the row, the palette, the theme and the stored choice.
- [x] **T03** Reminder notifications never show the note.
- [x] **T04** The page as drawn: the sections, the notifications row, the delete card, and sheets that open over the bottom bar.
- [x] **T05** «الدعم والتواصل» opens a WhatsApp chat with the owner, the message already started.

## Notes

- **T01.** `EnStrings` stays in the code, reached only by the tests that check the left-to-right layout. No phone can open it any more. A saved `locale` row on an old phone is read by nothing.
- **T03.** The notification now has a title only, so the body left the port too. The launch reconcile schedules every pending notification again under the same id, so one scheduled earlier with its note is replaced the first time the new version opens.
- **T04, when the row shows.** Whenever the permission is known and is not "allowed". Before Android 13 a phone reports a blocked permission as plain "denied", the same word Android 13 and later use for "never asked", so the two cannot be told apart. On Android 13 and later the row therefore also shows to someone who has not made a reminder yet; it is still true, since nothing would reach them. If the permission cannot be read, nothing is claimed.
- **T04, trap.** The settings are read when the app starts, long before the page is opened. A permission given in between (from the reminder form) would have left a false «مقفولة», so the page asks again when it is first built and each time the app comes back.
- **T04, the sheets.** They opened inside the tab, under the bottom bar. With the largest text on a small phone the delete confirmation was cut off and «إلغاء» could not be reached. Both sheets now open over the bar and scroll. The confirmation is the shared one, so deleting a single paper gets the same fix.
- **Published privacy policy.** Its deletion list names «حذف كل المستندات» and «حذف كل التذكيرات», in Arabic and in English. Both buttons are gone in this version, so the page has to change on the day 1.1.0 goes out (F44), not before: 1.0.x still has them.
- **T05.** Asked by the owner on 2026-12-29 while trying the page. The number and the words are theirs. The message is «السلام عليكم، أنا بكلمك من تطبيق ورقتي (الإصدار …).» and «رسالتي:» on a second line; the user finishes it and sends it, the app sends nothing. The link is `https://wa.me/20…`, which WhatsApp opens itself; without WhatsApp the browser shows its page. Spaces are written `%20`, not `+`. The support email stays on the published pages.
