# F46 · The design of Home and the splash

- **Status:** done, 10 / 10, and walked on the phone. The PR into `develop` is open; the owner merges it.
- **Branch:** `feature/home-and-splash`, cut from `develop` at `6d894bd` (the PR #49 merge).
- **Depends on:** F41 (Home and مستنداتي as they are now).
- **Blocks:** F43 (the video). Its scenes 2 and 10 are taken from this Home, and its splash task (T12) moved here. The F43 plan and draft storyboard are on `feature/video-and-splash`.
- **Design:** [F46-home-mockup.html](../design/F46-home-mockup.html), approved. Rejected: [mockup-2](../design/F46-home-mockup-2.html) and [mockup-3](../design/F46-home-mockup-3.html).
- **Progress:** 10 / 10

## Why this feature exists

The owner's words on Home (2026-12-27): the main colour feels dark in the camera circle, the rest of the screen feels empty, and the header and the video circle look primitive. Home has to look like it belongs with «مستنداتي» and «التذكيرات».

## Decisions

| # | Decision |
|---|---|
| **D1** | **The header is «ورقتي»**, at the size and place of the titles of «مستنداتي» and «التذكيرات». |
| **D2** | **One white card for taking the photo.** A camera tile replaces the 200 dp circle, in the shape of the camera tile of the empty «مستنداتي», with «صوّر ورقتك» under it. The whole card is pressed. |
| **D3** | **The gallery is a row of its own**, «اختار صورة من الموبايل». This reverses F34, which had removed the row. |
| **D4** | **The last paper comes back, one card only**, with «اسمع الشرح» and «التفاصيل», in the look of the cards of «مستنداتي» and without the snippet. F34 had removed the recent papers from Home. |
| **D5** | **The video circle goes.** Before the first paper there is a card «شوف إزاي» under the gallery row; after it, a small button at the end of the header. |
| **D6** | **«فاضلك ورقتين النهارده» sits under «صوّر ورقتك»** when two papers or fewer are left, as the rule is today. Otherwise the line there is «وأنا أقراهالك وأشرحها بصوتي». |
| **D7** | **No paper is read or animated on Home.** This is why mockup-2 was rejected. |
| **D8** | **The still picture of a letter stays in the photo card**, exactly as drawn (owner, 2026-12-27). It never moves. |
| **D9** | **The splash is «نور بيولّع»** (owner, 2026-12-27), motion 2 in [F46-splash-and-onboarding-mockup.html](../design/F46-splash-and-onboarding-mockup.html). Teal background, the app's logo, no name. The whole logo is there from the first frame, dim; light spreads from the centre of the network until all of it is lit; then the teal shrinks into the camera tile of Home. About two seconds, while the app loads behind it. **Changed on 2026-12-27, after he saw it on the phone:** the dim logo looked transparent at the start, so the logo is whole and lit from the first native frame, and never changes. Only the dots of its network glint once, 600 ms, then the teal shrinks as before. **Final, the same day:** he dropped the glint too. The logo stands still, with no light on it, and the teal shrinks as soon as Home is ready. |
| **D10** | **There is no onboarding page** (owner, 2026-12-27): the app is for people who cannot read. The first launch goes from the splash straight to Home. The video of F43 takes over the teaching, and F43 decides how the first launch starts it. |

## Files kept for the work

- [F46-letter.html](../design/F46-letter.html): the source of the letter in the photo card. Render it to the asset; do not cut it out of the mock-up.
- [F46-test-paper.jpg](../design/F46-test-paper.jpg): the same invented letter as a photo on a table, for the device pass. Its date is 20/1/2027, a day above 12, so the swapped day and month bug cannot show.
- [F46-onboarding-mockup.html](../design/F46-onboarding-mockup.html): three ideas for the page that D10 dropped. Kept as a record only.

## Scope fence: not in this feature

| Not here | Where it goes |
|---|---|
| The video itself, and what its buttons play | F43 |
| Sharing from WhatsApp | F45 |
| The camera, crop and result screens | unchanged |
| The bottom bar | unchanged |

## What the code showed (2026-12-27)

1. **`HomeCubit` knows only the usage count.** It needs the saved papers too. `WatchPapers` is already in `core/papers/usecases`.
2. **The paper card belongs to `features/paper`**, and Home may not import it. Proposal: the router hands Home the card, as it already hands it `onScan` and `onPickImage`.
3. **`PapersListScreen` keeps the playing state of a card itself** (which card, pause, stop on leaving, recording how far it was heard). Home needs the same behaviour for one card, so it is taken out and shared, not copied.
4. **The two tabs stay alive together** in an `indexedStack`. A voice started on Home has to stop when the user leaves Home, as it does in «مستنداتي».
5. **Seven test files name the old Home parts**, three of them in `test/integration`.
6. **The first-run gate touches 6 test files under `test/app` and `test/support`**, besides `test/features/onboarding`. `app.dart` also waits for `OnboardingUnknown` to resolve before it shows the app, and `router` redirects by it.
7. **`permission_service.dart`, the settings repository and the reminders only mention onboarding in comments.** They need no change.
8. **`LaunchHandOff` has no minimum display time, on purpose (F28).** D9 changes that: the light plays once to its end even when the app is ready sooner. The cost in launch time is measured and written here.
9. **The RMX2001 runs Android 11**, so the native splash there is `launch_background.xml`, not the Android 12 icon. Both have to draw the first frame of D9, the whole logo dimmed.

## Tasks

One commit per task, pushed, with the task ticked here in the same commit. No comments in code. Gate: `dart format .`, `flutter analyze`, and the tests of the touched files; the full `flutter test --concurrency=2` at the end of each phase. Read the counter line: exit code 0 is not a pass.

### Phase 1: Home

- [x] **T01** `HomeCubit` also watches the saved papers and gives the newest one, with its loading and failed states. A failure hides the card and leaves the camera usable. *(Both streams are cancelled together: one after the other left Drift's second cancel waiting for a clock that no longer runs, and the journey tests hung.)*
- [x] **T02** The header and the photo card with the letter (D1, D2, D6, D8). `ShutterButton` and `CaptureControls` go, with their tests. *(The gallery row came with this task, because the old circle went with `CaptureControls`. The clock chip of the paper cards is now shared, in `core/widgets`. The letter asset is cut at the line «الآتية:», as in the mock-up.)*
- [x] **T03** The gallery row and the two forms of «شوف إزاي» (D3, D5). `IntroVideoCircle` goes. The buttons stay disabled until F43. *(When the papers cannot be read, the small button shows, because the card would claim that there is no paper yet.)*
- [x] **T04** The last paper (D4), playing, pausing and stopping as in «مستنداتي». *(The playing state left `PapersListScreen` for `PaperCardsPlayer`, which both tabs use. The router hands Home the card. Pressing the camera or the gallery stops the voice at once, before the connection check.)*
- [x] **T05** Large Text, High Contrast and a small screen; then the full test run. *(The desk behind the letter has a color of its own, `photoDesk`: in High Contrast the old one was white, and the letter vanished into the card. Full run: 2676 passed.)*

### Phase 2: the first launch and the splash

- [x] **T06** The onboarding page, its route, gate, strings and tests go (D10). The stored `onboardingSeen` row of people who update is left alone. *(The setting key stays, because «حذف كل بيانات التطبيق» still carries the old row over.)*
- [x] **T07** The native first frame: the dimmed logo on teal on Android 11 and below, on Android 12 and above, and on iOS, from `generate_brand_assets.dart`. *(The mark is 200 dp on every layer now, not 128, and the teal is `#0E7C86`, the color of the camera tile. The guard for the Android 12 mask measures the ink itself: the ring reaches 92 of the 96 dp.)*
- [x] **T08** The light, then the teal shrinking into the camera tile (D9). When the app opens on another page (a reminder, a recovered photo), the teal fades instead. Reduced motion shows the lit logo, then fades. *(The app is mounted only when the light is over, so its two long first frames fall on a still, lit logo and not inside the motion. That costs launch time, which T10 measures: from Flutter's first frame, 1130 ms of light, then the first frames of Home, then 550 ms for the teal to land.)*

### Phase 3: the close

- [x] **T09** The full gate, and a review of the whole branch. *(The review found one gap: a recovered photo was looked up only after the splash, so the teal landed on the tile and then the crop page opened. It is looked up during the light now, and the teal fades. Full run: 2657 passed.)*
- [x] **T10** The device pass on the RMX2001, only when the owner says the phone is free: launch time and late frames before and after, both states of Home, the voice stopping when Home is left. Then one PR into `develop`; the owner merges it. *(Walked on 2026-12-27; the results are below.)*

## The device pass (RMX2001, 2026-12-27)

The dev release at `3ea512d`, on staging, installed over the build from before F46 (03:10 the same day). The saved papers stayed.

**Launch time.** Five cold launches of each build, timed from a screen recording. The clock starts when the teal covers the screen.

| | Before F46 | After F46 |
|---|---|---|
| The teal leaves | 523 to 571 ms | 1726 to 1888 ms |
| Home stands still | 890 to 907 ms | 2066 to 2228 ms |

The light therefore costs about **1.2 seconds** on every cold launch. This is D9's choice, not a slower app: Android reports its first frame at the same time in both builds, about 0.57 s.

**Late frames.** In the launch that was read frame by frame, none fell inside the light or the landing. The long first frames of Home (33 to 36 ms) fell on the still, lit logo. The logo did not move or change when Flutter took over from the native splash.

**Walked, and correct:**
- The last paper on Home plays, pauses and resumes. The voice stops on moving to التذكيرات and on returning from a paper.
- Pressing the camera ends the paper's voice. What is heard there is the line that asks for the permission.
- The invented letter, chosen from the gallery row, was explained on staging with the right date (20 January), and its card took the place of the last paper on Home.

**Not walked on the phone:** Home before the first paper, because the phone has saved papers and they were not to be deleted; and a launch from a reminder or with a recovered photo. Tests cover all three.

**Seen, and older than F46:** the server cuts a long title («دعوة اجتماع أولياء…»), so the cut shows on Home too.

### After the splash changed (the same day)

Five cold launches of the build with the lit logo and the glint, timed the same way. The first launch after the install is left out: it stood still at 2978 ms, because Android does extra work then.

| | Before F46 | Dim logo, then light | Lit logo, then glint |
|---|---|---|---|
| The teal leaves | 523 to 571 ms | 1726 to 1888 ms | 1244 to 1261 ms |
| Home stands still | 890 to 907 ms | 2066 to 2228 ms | 1586 to 1601 ms |

The logo did not move or change brightness when Flutter took over. The native mark and the Flutter asset are the same bytes again, and `native_splash_test` holds them to it.

### The final splash: no light (the same day)

Four cold launches, timed the same way; the first one after the install is left out again (2545 ms). The teal leaves at 650 to 696 ms, and Home stands still at **980 to 1038 ms**, about 0.1 s more than before F46. The rest is the teal landing, which takes 550 ms where the old fade took 300 ms. `LaunchLight` is gone, and the app is mounted as soon as it is ready, with no waiting.
