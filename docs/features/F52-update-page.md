# F52 · The update page

- **Status:** done, 4 of 4. Seen, heard and accepted by the owner on the RMX2001 on 2026-12-29.
- **Branch:** `feature/update-page`, cut from `develop` (b826ae7).
- **Asked by the owner:** 2026-12-29. The drawing and the words were agreed the same day: https://claude.ai/artifact/4Ftf7uVQMhMSzcqhRBGzv1 (the first of the two looks).

When the installed version is below `minimum_app_version`, the app opens on one page that says so, aloud too, with a button to the store. Before this, only a refused paper told the user anything, and it said "a problem, try again".

## Decisions

- **It replaces the whole app, as soon as it opens** (the owner). Saved papers cannot be opened until the update; reminders already set still arrive.
- **It is the opening screen, kept.** The mark moves up from where the splash left it, then the words appear.
- **The line opens with «تطبيق ورقتي»**, one word more than the title on the screen, and ends with «زي ما هما» (the owner, after hearing it, 2026-12-29).
- **The line is said once.** «اسمع تاني» says it again.
- **It stays without internet**, because the last minimum heard from the server is kept on the phone.

## Tasks

- [x] **T01** `get-usage` sends `minimum_app_version`.
- [x] **T02** The app keeps it and compares it with its own version.
- [x] **T03** The page, its line in both voices, and the opening of the app around it.
- [x] **T04** `get-usage` on staging, and the page on the phone.

## Notes

- **T01.** The field is additive: 1.0.x reads named keys only. Production needs `get-usage` deployed with 1.1.0 (F44), or the page never shows.
- **T02.** The app had a `RuntimeConfig` with a minimum in it, but nothing ever filled it from the server. The launch's own usage sync already runs on every opening, so the minimum travels with it instead of a request of its own.
- **T02, when it stays silent.** No minimum heard yet, a text that is not three numbers, a failed read of the database, or a phone that could not say which version is installed: the app opens. A guess here would shut a working app.
- **T03, the first time.** The sync runs after the splash, so the very first opening after a version is retired shows Home for a moment and then the page. Every opening after it goes straight to the page.
- **T03, the way back.** While the page is up the app asks the server again on each opening. If the minimum is lowered, the app opens by itself.
- **T03, a refusal in the middle.** An app left open for days learns nothing new until a paper is refused. A failed explanation therefore asks the server too, and the page takes over if the version is the reason.
- **T03, words the owner has not seen:** «مقدرناش نفتح المتجر. افتحه من موبايلك واكتب ورقتي.», shown only when nothing on the phone can open the store.
- **T03, a re-recorded line was not heard.** `just_audio` copies each recording out of the app the first time it is played, and never looks at the app again, so an update kept speaking the old words. The copies are now deleted once at each start, before anything can play. The players were not touched. Found by the owner on the phone; no test on the computer could have shown it.
- **T04.** Staging's minimum was raised to 9.0.0 for the phone check and put back to 1.0.0. The new line was confirmed by recording the phone's own sound and comparing it with both recordings (0.94 against the new one).
- **Trap for whoever retires a version.** Raise `minimum_app_version` only after the newer version is live in the store for everyone (`docs/RELEASE.md` §5).
- **iOS.** The store address is Google Play's. The iOS app is not published; it needs its own address first.
- **Two test runs must not start in the same second**: they fight over `build/unit_test_assets` and one crashes.
