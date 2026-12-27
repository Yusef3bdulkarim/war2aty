# F46 · The design of Home and the splash

- **Status:** the Home design was approved by the owner on 2026-12-27. The splash design comes after Home is built. No code yet.
- **Branch:** `feature/home-and-splash`, cut from `develop` at `6d894bd` (the PR #49 merge).
- **Depends on:** F41 (Home and مستنداتي as they are now).
- **Blocks:** F43 (the video). Its scenes 2 and 10 are taken from this Home, and its splash task (T12) moved here. The F43 plan and draft storyboard are on `feature/video-and-splash`.
- **Design:** [F46-home-mockup.html](../design/F46-home-mockup.html), approved. Rejected: [mockup-2](../design/F46-home-mockup-2.html) and [mockup-3](../design/F46-home-mockup-3.html).
- **Progress:** 0 / 9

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
| **D9** | **The splash is «نور بيولّع»** (owner, 2026-12-27), motion 2 in [F46-splash-and-onboarding-mockup.html](../design/F46-splash-and-onboarding-mockup.html). Teal background, the app's logo, no name. The whole logo is there from the first frame, dim; light spreads from the centre of the network until all of it is lit; then the teal shrinks into the camera tile of Home. About two seconds, while the app loads behind it. |

## Open, for the owner

- **The first-open page.** Added to this feature by the owner on 2026-12-27. He rejected the first proposal whole (logo, three steps, one button). Three different ideas are in [F46-onboarding-mockup.html](../design/F46-onboarding-mockup.html): choosing the voice, a story of three pages, three large words. He picks one.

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

## Tasks

One commit per task, pushed, with the task ticked here in the same commit. No comments in code. Gate: `dart format .`, `flutter analyze`, and the tests of the touched files; the full `flutter test --concurrency=2` at the end of each phase.

### Phase 1: Home

- [ ] **T01** `HomeCubit` also watches the saved papers and gives the newest one, with its loading and failed states. A failure hides the card and leaves the camera usable.
- [ ] **T02** The header and the photo card (D1, D2, D6). `ShutterButton` and `CaptureControls` go, with their tests.
- [ ] **T03** The gallery row and the two forms of «شوف إزاي» (D3, D5). `IntroVideoCircle` goes. The buttons stay disabled until F43.
- [ ] **T04** The last paper (D4), playing, pausing and stopping as in «مستنداتي».
- [ ] **T05** Large Text, High Contrast and a small screen; then the full test run. **Stop: the owner sees Home on his phone.**

### Phase 2: the splash

- [ ] **T06** The direction in words, then one drawing. **Stop: the owner approves it by eye.**
- [ ] **T07** The splash, continuing from Android 12's own icon screen without a jump, and never holding back an app that is ready. Launch time and late frames measured before and after on the RMX2001.

### Phase 3: the close

- [ ] **T08** The full gate, and a review of the whole branch.
- [ ] **T09** The device pass on the RMX2001, then one PR into `develop`.
