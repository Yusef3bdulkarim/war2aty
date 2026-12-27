# F41 · Home and مستنداتي

- **Status:** plan written 2026-12-26, approved the same day with all four questions answered. Built and on the owner's phone. The device pass (T24) added T25–T27 and is done; the PR into `develop` is open.
- **Branch:** `feature/home-and-documents`, cut from `develop` at `ed8a107` (the PR #47 merge, so the tree carries F35–F40 and F42).
- **Depends on:** F38 (papers), F39+F40 (capture flow, result screen), F42 (the voice).
- **Decisions source:** [F34](F34-non-reader-pivot.md) (Home, مستنداتي, Amendments), [roadmap review](roadmap-review-2026-12-10.md), D11–D13 of [F42](F42-on-device-egyptian-voice.md).
- **Design source:** canvas «ورقتي — الشاشات الجديدة» (https://claude.ai/artifact/X9rLoR8AHtmrKq3JTDgbVt), artboards `Main` and `Documents`. Calm and plain, no drawings (owner, 2026-12-26).
- **Progress:** 27 / 27

## Why this feature exists

A new paper is saved but appears nowhere once its result screen is closed: مستنداتي and Home still read the old document tables, which v4 emptied. Until F41 lands, no build can be released.

At the end of F41:

1. Home has one job: photograph a paper.
2. مستنداتي lists every paper, the ones with a coming date first, and plays any of them in place.
3. A row opens the same result screen, and a paper can be deleted from there.
4. The old saved-documents code, the unused part of the old reader and the seven old tables are gone.

## What the code showed (2026-12-26)

Four findings that change what the older documents say.

1. **"Delete all" in Settings does not delete the new papers.** «حذف كل المستندات» and «حذف كل بيانات التطبيق» call `DeleteAllDocuments`, which clears the old tables only. `DeleteAllPapers` is registered and nothing calls it. The user is told that everything was deleted while the photos and explanations stay on the phone. Fixed early, in T03.
2. **`audio_reader` cannot be deleted whole.** F42 D12 says F41 deletes it, but the device voice, F42's fallback, runs on part of it (`ReadingQueue`, `TextToSpeechService`, the `flutter_tts` service, chunking, language runs, voice selection, transliteration). T19 deletes only what nothing uses.
3. **An afternoon hour printed the 12-hour way is lost.** `isTimeSupported` looks for `15:00` or its bare form in the reading, so a paper that prints «3:00 م» fails the check: the hour is dropped and the paper is marked `partial`. It belongs with the `date.text` hour check, so T02 fixes both.
4. **The scan button in مستنداتي's empty state skips the pre-capture check** (F39 D3): it opens the camera directly, even offline. Fixed in T11. The reminders tab has the same button and the same gap; reminders are outside this feature, so it is only recorded here.

## Decisions

| # | Decision |
|---|---|
| **D1** | **The part of the day uses the server's bounds** (`partOfDay` in `explain-grounding.ts`): 5–11 الصبح, 12–14 الضهر, 15–17 العصر, anything else بالليل. The card and the voice then say the same thing. |
| **D2** | *(Order replaced 2026-12-27: one list, newest first. The rule below still decides the days-left label.)* **"Has a coming date" means the event day is today or later, on the Cairo calendar.** Today's paper stays on top all day. A past date moves the paper to «الباقي». |
| **D3** | *(Replaced 2026-12-27: no photo in the list.)* **The small picture in a row is the real photo**, not the drawn page on the canvas. If the photo is missing, a plain document icon takes its place. |
| **D4** | **The list plays through `VoicePlaybackCubit`**, choosing between replaying the script, replaying the old file and reading from the start exactly as the result screen does (`PaperVoiceStart`). One paper at a time. The voice stops when the user leaves the tab, opens a paper or starts a scan. |
| **D5** | **The shutter always pulses** (owner, 2026-12-26, on the phone), except when the phone asks for reduced motion. It replaces «while there are no saved papers» (T25). |
| **D6** | **No limit on the number of saved papers** (F38 D8 left this to F41 or F44). New papers no longer save audio, so a paper costs one photo of at most 2000 px. F44 may look at it again with real numbers. |
| **D7** | **The Settings screen does not change.** Only the use case behind its two delete rows does (T03). «أنواع الأوراق المدعومة» stays, so `DocumentCategory` and its style stay with it. |
| **D8** | **Migration is v6.** The real upgrade is v3 → v6, because 1.0.x ships v3; v4 and v5 exist on development phones only. |
| **D9** | **The video circle and the «؟» are built now and do nothing until F43** (owner, 2026-12-26, answering Q1; the same rule as F39 D6). The circle is the green ring and a play icon, without the canvas's small drawing. |

## The owner's answers (2026-12-26)

| # | Answer |
|---|---|
| **Q1** | The video circle and the «؟» are built now (D9). |
| **Q2** | Delete is a quiet «امسح الورقة» row with a trash icon after the last card, shown only when the paper was opened from مستنداتي. |
| **Q3** | One small line under the shutter during the last two papers of the day: «فاضلك ورقتين النهارده», then «فاضلك ورقة واحدة النهارده». |
| **Q4** | One run up to T23 with a report at the end, then the device pass together. |

## Scope fence: not in this feature

| Not here | Where it goes |
|---|---|
| The video, what the circle and the «؟» play, the splash | F43 |
| Share from WhatsApp | F45 |
| Reminders, their tab, the bell | later |
| Settings screen | done in F42 |
| Privacy wording | rewritten once, in F44 |
| `ocr-document`, `analyze-document` and the validators they share | never while 1.0.x is in use |
| Search, filters, notes, rename, change type | removed by F34 |
| iOS | after the pivot; kept compiling |

## How every task is run

1. Implement.
2. Gate: `dart format .`, `flutter analyze`, the tests of the touched files, and `deno test` for T02. Read the counter lines; exit code 0 is not a pass. The full `flutter test` runs at each phase end.
3. Self-review with `/flutter-code-review`, then a review of the diff. Every finding is fixed before the commit.
4. One commit per task (`feat(f41): … [T##]`), pushed, with the task ticked here in the same commit.

By Q4 there is no stop for a model switch.

One PR into `develop`, after the device pass.

## Tasks

### Phase 0: fixes first

- [x] **T01** «٣ بالليل» for 15:00. `paperAppointmentTime` in `ar_strings.dart` knows only الصبح and بالليل; give it D1's four parts of the day. English already uses AM/PM and does not change. *Test:* 15:00 is «الساعة 3 العصر», plus the hours at each boundary (0, 4, 5, 11, 12, 14, 15, 17, 18).
  - Midnight changes too: it was «12 الصبح» on the card while the server says «بالليل». An old test held the wrong word and was corrected.
- [x] **T02** Server: the hour in the date card. (a) An hour written in `date.text` must agree with the grounded `time`, or be printed in the reading when there is no `time`; otherwise the text is rebuilt, as a wrong day already is. (b) An hour printed the 12-hour way («3:00 م», «3 مساءً», «3 العصر») supports `15:00`. The change stays in the explain path, because `isTimeSupported` is shared with `analyze-document`. Deploy to staging. *Test:* one per case, including a morning hour that must not support an afternoon one.
  - `printed-clock.ts` reads the hours a text states: digits with minutes, a part of the day, or «الساعة» before them. Hours written in words («الساعة تلاتة») are not checked, like amounts in words.
  - An hour printed with no part of the day («3:00», «الساعة 3») still does not support 15:00: the paper does not say which half of the day it is, so the card leaves the hour out and the text keeps the paper's own words.
  - An hour in the text that is printed anywhere on the paper stands, so «من ١٠ لحد ١٢» survives.
  - `deno test`: 1327 passed, 0 failed, 83 ignored (they need the local stack).
  - **Deployed to staging** (`explain-document` v6 on `jecujrsvbmashkpobtsz`) with the owner's permission. Production was not touched. **Trap:** the Supabase CLI on this machine is linked to `war2aty-prod`, so every deploy must name `--project-ref`.
- [x] **T03** "Delete all" deletes the papers. `SettingsCubit` and `DeleteAllAppData` call `DeleteAllPapers`, which also removes the photos and the saved audio. The Settings screen does not change. *Test:* both actions leave no paper behind, and a failure is still reported.
  - `DeleteAllDocuments` has no caller left; T20 removes it. The old tables have been empty since v4, so nothing is left behind by not calling it.
  - **For T12:** the photo and audio stores hide a file that could not be deleted, so a delete can be reported as done with the encrypted file still there. T12 makes them report it, for one paper and for all of them.

### Phase A: what both screens need

- [x] **T04** One shared way to start a paper's voice, and one listener for its failure. The result screen uses both; behaviour is unchanged.
  - The list lives in `features/paper`, not in `saved_papers`: it needs the same voice start, failure line and paper entity, and a feature screen never imports another feature. So `PaperVoiceStart` did not have to move to `core/`, and T18 can delete `saved_papers` whole.
- [x] **T05** The split, as a pure use case: papers with a coming date first (nearest day, then hour), the rest newest first (D2). With it, the label for the days left: النهارده, بكرة, يومين, «3 أيام», «12 يوم». *Test:* the order, a date of today, a past date, the Cairo day around midnight, and each plural form.

### Phase B: مستنداتي

- [x] **T06** The list's cubit over `WatchPapers` and T05, with sealed states: loading, empty, ready, error.
- [x] **T07** The row from the canvas: photo, title, days-left chip or short date, 50 px play button. The photo is decrypted once per row and decoded at its small size.
  - The photo is decrypted when its row is built and dropped when the row leaves the screen, so only the visible rows hold one.
- [x] **T08** The screen: title with the «؟» (D9) and two sections («عليها ميعاد», «الباقي»), an empty section hidden. It takes over the `/saved` route, and a row opens `/paper/:id`. Loading and error states, RTL, Large Text, High Contrast.
- [x] **T09** The back arrow of a paper opened from the list returns to the list. Today it always goes Home. A freshly explained paper still goes Home.
- [x] **T10** Play in the list (D4): the filling ring and pause, the chosen speed, the highlighted row, and the spoken line when the voice fails. A reading that had to start from scratch is recorded, as on the result screen. *Test:* one paper at a time, and the voice stops on leaving the tab, opening a paper and scanning.
  - `OnScreenListener` tells the list when its tab is left or another screen covers it (it follows `TickerMode`, which the tab shell switches off). It is also what groups the papers again each time the list is shown, so a paper whose day has passed moves down.
- [x] **T11** The empty state: the copy says papers are saved by themselves, `docs_empty` is spoken when the tab opens empty, and the scan button goes through the pre-capture check.
  - `docs_empty` is not spoken on returning from deleting the last paper, so it does not cut off `docs_delete_done`.
- [x] **T12** Delete (Q2): the existing confirmation sheet with `docs_delete_confirm`, then back to the list with `docs_delete_done`. The reading stops before the question is spoken. *Test:* cancel deletes nothing; confirm removes the row, the photo and the audio; a failure is shown.
  - The photo and audio stores now report a file they could not delete. The paper then stays in the list and the user is told, instead of hearing that it was deleted.

### Phase C: Home

- [x] **T13** `HomeCubit` drops the recent documents and the coming reminder, and learns whether any paper is saved through a light query. It keeps watching the daily usage, because that sync is also what reads `explain_enabled`. The launch screen still waits for Home to be ready.
- [x] **T14** The layout from the canvas: «عندك ورقة مش فاهمها؟», the video circle (D9), the 200 px shutter, and the blue 64 px gallery circle on its edge. Removed: the subtitle, the privacy sentence, the gallery row, the recent strip, the reminder card, the empty state. RTL, Large Text, screen-reader labels.
  - The title is 20 px, not the canvas's 24: at 24 it wraps to two lines, and F34 asks for one. A test holds it to one line on a 360 px phone.
- [x] **T15** The pulse (D5).
- [x] **T16** The line for the last two papers (Q3).
  - `get-usage` reported `analyze-document`'s limit of 3, which only 1.0.x uses, so the line would have said «فاضلك ورقتين» after the first of five papers. It now also sends `explain_daily_limit` and `explain_remaining_today` (additive; the old fields are unchanged), and the app reads those when they are there. This also corrects «حدود الاستخدام» in Settings, which counted against 3.
  - **Deployed to staging** (`get-usage` v13) with the owner's permission; production was not touched. F44 must deploy it to production **before** the new build.
- [x] **T17** The camera permission sheet speaks `camera_permission`. The recorded line says the button is «في وسط الشاشة», but the sheet sits at the bottom. The owner approves a wording that is true, it is re-recorded in both voices with F42's tool, and only then is it connected. This replaces F39 D7, which left the sheet silent.
  - Approved by the owner and recorded in both voices (5.2 s and 5.5 s) with `generate-fixed-lines.ts`; not heard on a phone yet (row 11).
  - Spoken once, when the sheet first appears, and silenced by its button, by a granted camera and by leaving.
  - Proposed wording: «محتاجين نفتح الكاميرا علشان تصوّر الورقة. دوس على أول زرار كبير تحت.» The sheet has three buttons at the bottom, and the first is the one that allows the camera.

### Phase D: removals

- [x] **T18** The old مستنداتي and details screen: their screens, widgets and cubits, `save_document`, the old Home widgets, the `/documents/:id` route, registrations and tests.
  - Also gone, because Home no longer shows a reminder: `WatchUpcomingReminder`, its repository and stub. `WatchDocuments` and the rest of the old use cases went with the screens.
- [x] **T19** The unused part of the old reader: `AudioReaderCubit`, its player bar, options sheet and failure listener, the start/stop/pause/resume/warm-up use cases, reading modes, number normalisation, and the stored voice and resume choice. What finding 2 lists stays.
  - What stays in `audio_reader` is what `ReadingQueue` needs; the default speed and its store stay in `core/audio`, shared with the player and Settings.
- [x] **T20** The `result_*` widgets, `DocumentAnalysis` and its parts, both mappers, the documents repository and the old image store. The launch step that removes 1.0.x's old image folder stays and keeps that folder's name itself.
  - `DocumentCategory` and its style stay for the Settings sheet (D7).
- [x] **T21** Migration v6: drop the seven tables, children first, with their indexes, DAO and enums. *Test:* v3 → v6 keeps the settings and the manual reminders, v5 → v6 keeps the papers, v1 and v2 still upgrade, and a new install has none of the seven.
  - The seven are dropped by name (`DROP TABLE IF EXISTS`), because their Dart classes are gone. Reminders linked to an old document are still deleted before their column goes, as in v4.
- [x] **T22** Strings nobody uses, from all three string files, and the documents that describe the removed code.
  - 124 strings removed from all three files; ten of them were already unused before F41. Comments elsewhere that still name a deleted class are left alone, per CLAUDE.md §11.

### Phase E: closing

- [x] **T23** The full gate (`dart format .`, `flutter analyze`, `flutter test`, `deno test`), then a review of the whole branch with its findings fixed.
  - `flutter analyze`: no errors or warnings, 7 infos. All tests pass.
  - An independent review of the new code found one real defect, old but easier to reach from the list: starting two papers quickly, or starting one and leaving at once, could leave a voice nobody could stop. `VoicePlaybackCubit` now lets only the latest request start. The new tests fail on the old code.
  - No Android build was made (no phone attached, little free memory). F41 changes no native file; T24 starts with the build.
- [x] **T24** The device pass with the owner on the RMX2001, then the PR, after T25–T27.

### Added by the device pass

- [x] **T25** The shutter always pulses (D5). `HomeState.invitesFirstPaper`, `SavedPapersPresence`, `WatchHasPapers` and `watchHasPapers()` then have no other use and go; `hasLoaded` waits for the usage only. *Tests:* the routing tests that settle Home need reduced motion, as `bootApp` already sets, because the pulse never ends.
  - `reduceMotion(tester)` in `test/support/pump_app.dart` is that setting, for any test that settles a screen with Home behind it.
  - Two `flutter test` runs at once crash the tool here: both write `build/unit_test_assets`.
- [x] **T26** A new look for مستنداتي, empty and with papers. The owner asked for a change without saying what. No UI before they choose.
  - Three plain mock-ups were shown on 2026-12-26 and all **rejected**. The page must have an identity of its own: drawings or moving things that express what the page is, not a sentence and a button. Agree on the idea in conversation first, then design.
  - **Agreed in conversation the same day:** a drawn folder is the page's identity, both when it is empty (large) and when it holds papers (small, above the list), and the folder itself is the scan button. No faces or animals.
  - Animated mock-up: `docs/design/F41-folder-mockup.html`. **Rejected** by the owner: it looks AI-made. The folder idea was not withdrawn; the drawing style was. No new mock-up before the style is agreed in conversation. A dashed sheet stands for the missing paper, so an empty folder never looks as if something is saved in it.
  - Second folder mock-up, made at the owner's request with a real material: `docs/design/F41-real-folder-mockup.html`. The page **is** the folder: a cloth cover with its spine on the right, and the pasted paper label is the scan button. With papers saved, the same cover slides up and the list comes out from under it. The cover opens once on entering; nothing moves all the time. **Rejected.** On 2026-12-26 the owner dropped the folder idea altogether and asked for a new one; the next idea is agreed in words before any mock-up.
  - **«الورق هو البطل», the idea agreed in words the same day:** the page is made of the user's own paper photos, large, turned with a swipe, so someone who cannot read finds a paper by its look. The paper being read grows and the rest step back. Empty, one blank sheet lies in the same place and is the scan button.
  - Mock-up: `docs/design/F41-paper-first-mockup.html`. **Rejected** on 2026-12-27: the owner wants something very simple, and to discuss it first. Dated papers come first, then newest first; a strip of small photos reaches any paper quickly; the blank sheet is always last; a tap on the paper opens its explanation. Motion happens once on entering (the papers fan out, the blank sheet falls) and on play. The sample papers are invented; the table under them is Poly Haven's `wood_table` and `wood_table_001` (CC0).
  - It changes what T07 and T08 built: the rows and the two section titles go. A paper without a photo (D3) needs an answer before the code.
  - The cloth comes from a photo of a 1904 register, Te Papa object 253540 (https://collections.tepapa.govt.nz/object/253540, «No Known Copyright Restrictions», full size 5472×3648 at https://media.tepapa.govt.nz/collection/513762/full), straightened, its label and marks covered, and tinted with the brand teal.
  - If approved, the code needs: light status-bar icons on this tab, a flat cover without the texture in High Contrast, and a still cover under reduced motion.
  - 2026-12-27: only the empty screen changes; the list with papers stays as built. The owner asked for one calm, simple drawing, with no paper, folder or camera in it. Three are in `docs/design/F41-calm-drawings-mockup.html` (a felucca, a plant on a shelf, a glass of tea); **rejected**, because the drawing must come from the app's own identity. The drawing is the scan button, with «صوّر ورقة» under it.
  - `docs/design/F41-brand-mark-mockup.html`: the logo itself, its ring and its network of points, with the paper's place left empty and «صوّر ورقة» written there. The points drift slightly and a light travels down to the empty place. The whole mark is the scan button. The owner likes the style, but it says «ورقتي», not «مستنداتي».
  - `docs/design/F41-sheets-mark-mockup.html`: the same style saying «مستنداتي»: three empty sheets drawn with the logo's points and lines, standing in its ring. They fan out once on entering, and a gold light runs around the front sheet, which carries «صوّر ورقة». **Rejected:** change the design entirely.
  - `docs/design/F41-paperclip-mockup.html`: one large paperclip in a single line, holding nothing. It draws itself once on entering, sways slightly, and carries the logo's gold light. Two grounds to choose from: the light one of the other tabs, and the splash teal. The clip is the scan button, with «صوّر ورقة» under it.
  - Owner, 2026-12-27: the «؟» leaves the header of مستنداتي (this amends D9 for this tab only; Home keeps its video circle), and the header changes in both states, empty and with papers.
  - `docs/design/F41-clip-header-mockup.html`: the splash teal as the header, with the title alone in it. Empty, the teal fills the page and the clip holds nothing. Once a paper is saved the same clip moves up and holds the list, which rises as a light sheet; the rows and section titles stay as built. Set aside: the owner wants something like the page's **original** design.
  - The original (`documents_empty_state.dart`, deleted in T18, readable at `59e677f^`): two overlapping sheets with a camera tile, «لسه مفيش ورق محفوظ», one line under it, a scan button, and **no header at all**.
  - `docs/design/F41-original-refined-mockup.html` shows it as it was, next to a refined version: the same elements, larger, in the app's teal, with lines that write themselves on the sheet. No title and no «؟» in either state; the list stays as built. **The empty state is approved** (2026-12-27) and built: `PapersEmptyState`. The sheets fan out once, the lines on the front one keep writing themselves, and both hold still under reduced motion. The drawing opens the camera like the button; for a screen reader only the button exists.
  - **Still open:** the owner also wants the list with papers changed. Decided by the owner on 2026-12-27: **one list, newest first**. This replaces D2 and F34's «dated papers on top», so the two sections and their titles go; the days left stay on the card.
  - `docs/design/F41-papers-list-mockup.html`: larger, calmer cards like the original page's, with a bigger photo, the date always shown, the days-left chip under it, and the play button. No search and no filters. **Rejected:** something completely different was asked for.
  - `docs/design/F41-papers-grid-mockup.html`: the approved empty drawing turned into the list. Every paper is a white sheet with its photo, name and date, and the teal tile on its corner plays it. The newest is large on top, the rest follow in two columns, newest first; the days left sit on the photo. **Rejected**, with a new rule: the paper's photo does not show in the list at all (this replaces D3).
  - `docs/design/F41-voice-notes-mockup.html`: each paper looks like a voice message, with its name, a round play button, a waveform that fills while it speaks, the date, and the days left. The newest is on top in the app's teal. The waveform is derived from the paper's own text, not measured from audio, because most papers keep no audio file. No type icons: the server sends no paper type. **Rejected:** the page has to look like one page in both states.
  - `docs/design/F41-one-page-mockup.html`: the list built only from the parts of the approved empty state. White cards with the same border, the same teal tile (here it plays), the same line (here it fills while the paper is read), and the same «صوّر ورقة» button, pinned at the bottom. Newest first, no photo, no header, no sections. The owner kept the direction and asked for three changes: a proper header (so «no header» above is over), a card that shows a tap opens the details and not only plays, and no «صوّر ورقة» button under the list.
  - `docs/design/F41-header-card-mockup.html`: three headers to choose from, and one new card. Recommended header: the teal bar with rounded bottom corners that the paper's own page already has, with the title, the number of papers and the nearest coming date, which opens its paper. The card: name, days left, date, two lines of the explanation, then «اسمع» on one side and «التفاصيل» on the other; a tap anywhere but «اسمع» opens the paper.
  - **Decided (owner, 2026-12-27): header 2**, the one like the reminders tab: «مستنداتي» on the light background with the number of papers in a pale teal pill. It shows only when there are papers. The empty state stays as approved and built, without a header. The card was shown with the headers and drew no objection.
  - **Built on 2026-12-27** (the steps as they were written first, then what differs):
    1. One list, newest first by `savedAt`. `GroupPapersByDate` and its two groups go, with `papersUpcomingTitle` and `papersRestTitle`; the days-left label stays.
    2. The header, with the count in all three string files and its Arabic plural forms (ورقة واحدة، ورقتين، 3 ورقات، 11 ورقة, or the same with مستند: ask nothing, follow the mock-up's «5 مستندات»).
    3. The new card in place of `PaperRow`: name, days left, date, two lines from `explanation.paragraphs`, a line, «اسمع» and «التفاصيل». While a paper plays, its tile shows pause and the ring or line of today's row keeps its meaning. One semantic button opens, one plays.
    4. No photo in the list: `PaperRowPhoto`, `PaperPhotoCubit`, `createPhotoCubit` and their tests go if nothing else uses them.
    5. Tests: the order, the plural forms, both taps, Large Text, High Contrast.
  - The order comes from `watchPapers()`, which already sorts by `savedAt`, newest first, and has its own test. The list does not sort again. `daysUntilEvent` is all that is left of `GroupPapersByDate`.
  - The line between the text and the buttons is the one that fills while the paper is read. The tile shows a spinner while the voice gets ready, then pause. The playing card keeps its teal border and background.
  - With large text (over 1.3) the days left and the date move under the name, so the name keeps the full width.
  - `LoadPaperImage` stays: the paper's own page uses it.
- [x] **T27** The camera permission sheet: one large button («السماح بالكاميرا», or «افتح الإعدادات» once the phone stops asking) and a ✕ that leaves. Approved by the owner on 2026-12-26 from `docs/design/F41-empty-list-and-camera-mockups.html`.
  - «اختار صورة» is gone from the sheet, since the gallery is on Home. «أول زرار كبير تحت» stays true, so nothing was recorded again.
  - The ✕ is there because the dimmed area behind the sheet is hidden from screen readers and iOS has no Back button.

- **The full suite on 2026-12-27**, the first one since T25: 2612 passed and 1 failed. The failure was a test left behind by T27, which still looked for «رجوع» on the camera sheet; it now taps the ✕. `flutter analyze`: no errors or warnings, 5 infos.

## Device pass (T24)

**Reported by the owner (2026-12-26):** the pulse stops with saved papers and returns when they are deleted, as it was built; the camera permission line is spoken (row 11). No answer yet on rows 3–9, 12, 14 and 15.


| # | Check | Expected |
|---|---|---|
| 1 | Home, with papers and without | the shutter pulses in both (after T25) |
| 2 | Both scan buttons, with and without internet | the camera or gallery opens; offline shows the no-internet screen and speaks |
| 3 | Explain two papers, one with a coming date | both are listed, the newest on top, and the dated one shows the right days left |
| 4 | Play a paper from the list, then another | the line in the card fills, and the first stops when the second starts |
| 5 | Leave the tab, open a paper, or scan while the list is speaking | the voice stops |
| 6 | Close the app, reopen it, open an old paper *(owed by F39)* | the same page, and it speaks |
| 7 | The same in airplane mode *(owed by F42)* | it speaks offline |
| 8 | Change the voice, then open an old paper *(owed by F42)* | note which voice it uses |
| 9 | Delete a paper, once with cancel and once with confirm *(owed by F39)* | the question and the result are spoken; the paper is gone only after confirming |
| 10 | «حذف كل المستندات» in Settings | مستنداتي is empty and says so aloud |
| 11 | Refuse the camera permission | the line is spoken and is true |
| 12 | A paper with an afternoon appointment | «العصر» on the card and in the voice |
| 13 | Update over 1.0.1 without uninstalling | the app opens, and settings and manual reminders are kept |
| 14 | Largest text size, and High Contrast | nothing is cut on Home or in the list |
| 15 | Scroll a long list | smooth on this phone |

**Installed on the RMX2001 on 2026-12-26:** dev release at `8c5fc02`, on staging, as an update over F42's build (database v5 → v6). It opens on the new Home with no crash. The checks above are still to be walked.

- **Updated on 2026-12-27** to `cbd6d90` (T25–T27), dev release on staging, installed over the old one. It opens with no crash; Home pulses, and مستنداتي shows its empty screen because the phone has no saved papers. The list with papers has not been seen on the phone yet.
- The dev build on the phone is signed with the **debug** key, while `flutter build apk --release` signs with the release key, so the update is refused. The APK was signed again with the debug key (`apksigner`), which keeps the saved papers.
- **Row 13 cannot be done with a local build:** the phone's 1.0.2 comes from Play and carries Play's key. It needs an internal-testing upload, so it moves to F44. The v3 → v6 upgrade is covered by tests only until then.

### Walked over adb on 2026-12-27

At the owner's request the table was walked from the computer on the RMX2001: eight invented papers through staging, taps over adb, and the phone's sound recorded and turned back into text. Final build `2210f27`.

| # | Result |
|---|---|
| 1 | Pass, with no papers and with papers |
| 2 | Pass. The camera opened its viewfinder and the gallery went through to the result; offline shows the no-internet screen and speaks. No photo was taken with the camera itself |
| 3 | Pass: newest on top, «يومين», «3 أيام», «9 أيام» and «11 يوم» are right |
| 4 | Pass |
| 5 | Pass for leaving the tab and opening a paper. A list with papers has no scan button, so scanning goes through leaving the tab |
| 6, 7 | Pass, together: an old paper after a restart, in airplane mode, read to its end |
| 8 | An old paper uses the **new** voice (median pitch 230 Hz, then 131 Hz) |
| 9 | Pass: the question and the result are spoken; cancel keeps the paper |
| 10 | Pass |
| 11 | Heard by the owner on 2026-12-26 |
| 12 | **Half:** the card says «الساعة 4 العصر», the voice says «الساعة 4 مساءً», the paper's own words. See below |
| 13 | Moved to F44 |
| 14 | Pass after two fixes |
| 15 | Pass: 60 frames a second, 1 late frame in about 120 |

**Fixed on the way, each with a test that failed first:**

- **A scan button worked only once.** `CaptureGateCubit` emitted a state equal to its current one for the second scan from the same source, and the cubit dropped it, so nothing opened until the app was restarted. Every earlier test scanned once.
- At the largest text size the tab names were cut («مستند…») and the gallery circle touched «صوّر ورقتك».
- After a saved paper was read to its end, its last card kept its moving speaking mark.

**Left open, for the owner:**

- Row 12: T02 keeps the paper's words when they agree with the hour, and «4 مساءً» does. Saying «العصر» means rebuilding the text on the server, and a deploy.
- **«المرة دي بس» on the camera prompt** (older than F41). Android closes the app about a minute after it goes to the background, so a picture being chosen in the gallery is lost without a word: `retrieveLostData` is never called. After that the sheet says the camera is blocked in Settings, although the system would still ask.
- A long title comes from the server already cut («دعوة اجتماع أولياء…»).
- A past date (a payment, a purchase) still gets the «ميعاد» card with a reminder button.

## After the merge (branch `fix/f41-followups`, 2026-12-27)

The first two points left open above, as three fixes. Each has a test that failed first.

1. **The voice says the hour in the card's words.** `explain-grounding.ts` rewords every hour that equals the grounded `time`: «الساعة ٤ مساءً» becomes «الساعة ٤ العصر». The rest of the sentence stays, and so does the script of its digits.
   - **Found on the phone:** the first version (staging v7) changed only `date.text`. On a real run the date text had no hour at all, while «أعمل إيه؟» showed and said «الساعة 4:00 مساءً» above a date card that said «العصر». The rule now covers `explain`, `todo`, `date` and `caution`.
   - Only an hour with a part of the day beside it, or one written the 24-hour way, is reworded. «الساعة ٤ بعد صلاة العصر» stays, or it would say العصر twice. The end of a range stays too, because the card does not show it.
   - The rewording runs before the repeats are removed, so a sentence that two cards share still matches.
   - An hour written in letters («الساعة الرابعة مساءً») is not reworded.
   - Papers explained before the deploy keep their old text and their saved voice.
2. **A photo chosen while Android had closed the app is not lost.** The first deferred launch step calls `retrieveLostData` and opens the crop screen on that photo. Leaving the crop screen lands on Home, since the picker is not under it any more.
   - Android only: the plugin throws on iOS, which does not close the app behind the picker.
   - The step uses `BootstrapStage.cleanup`: deferred steps show no stage, and a new one would need a launch line nobody sees.
3. **After «المرة دي بس» the sheet offers the prompt again.** `permission_handler` guesses `permanentlyDenied` from «refused once before» and «no rationale to show», which is also how an expired one-time grant looks. On Android, `PermissionHandlerService.check` now reports the camera as `denied`, and only the answer of `request()` can say it is blocked.
   - The cost: someone who really blocked the camera sees «السماح بالكاميرا» first, and the first tap changes the sheet to «افتح الإعدادات». Android offers no way to know without asking.
   - **Found on the phone:** with only that change, a camera that really was blocked got a button that did nothing. The request answered "blocked", and the check on the resume right after it answered `denied` and wiped the answer. `CameraPermissionCubit` now keeps a request's "blocked" until the user is sent to Settings or the camera is granted.
   - **Known limit:** closing the system prompt with Back, without choosing, after an expired one-time grant makes the plugin answer "blocked" too, exactly as a real block does. The sheet then says «افتح الإعدادات», which still works, and it offers the prompt again the next time it opens.
   - The camera row in Settings follows the same rule, so on Android it no longer says the camera is blocked.
   - iOS and the notification permission are unchanged.

**Walked over adb on the RMX2001 on 2026-12-27**, on staging:

| Check | Result |
|---|---|
| The old build, one-time grant expired | «الكاميرا مقفولة من إعدادات الموبايل»: the bug |
| The new build over it, same permission state | «السماح بالكاميرا»; the system prompt opens, and «Only this time» opens the camera |
| Gallery left open until Android closed the app (56 seconds, "one-time permission revoked"), then a photo chosen | the app starts again and opens the crop screen on that photo; Back lands on Home |
| Refused twice, so really blocked | the first tap says it is blocked, the second opens Settings |
| «Ask every time» chosen in Settings, then back | «السماح بالكاميرا» again |

| An invented invitation for «10/1/2027 الساعة 4:00 مساءً», explained and recorded on staging v8 | «الساعة 4 العصر» on «أعمل إيه؟» and on the date card, and the voice says it both times |

**Deployed to staging** (`explain-document` v7, then v8) with the owner's permission each time. Production was not touched; F44 deploys it.

**Found on the way, not fixed here (older than F41): the day and the month can be swapped.** On one of two runs of that invitation the model returned `2027-10-01` for «10/1/2027», so the card and the voice said 1 October instead of 10 January. `isDateTraceable` only asks that the year, the month and the day appear somewhere in the reading, so a swapped date passes; `contradictsDate` then sees the paper's own date as the wrong one and rebuilds the text from the swapped date. `develop` gives the same result.

## Risks

- **Decrypting photos while scrolling** is no longer a risk: the list shows no photo since T26. Row 15 still checks the scrolling itself.
- **A paper without a saved script** (explained while the voice server was unreachable) needs the internet, or the phone's own voice, to play from the list. This is F42's behaviour, now visible in one more place.
- **T18–T21 delete a lot.** They come after both screens work, and each one leaves the tests green.
