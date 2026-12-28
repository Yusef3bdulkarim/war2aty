# F43 · The teaching video

- **Status:** done, waiting for the merge. On 2026-12-28 the owner rejected the separate scenes of the storyboard and approved one continuous film: [approved.mp4](../design/F43-film/approved.mp4). It replaces the storyboard; `F43-storyboard.html` is kept as a record.
- **Branch:** `feature/video-and-splash`, cut from `develop` at `6d894bd` (the PR #49 merge).
- **Depends on:** F39+F40 (crop, result), F41 (مستنداتي), F42 (the voices and the line generator), F45 (sharing from WhatsApp), F46 (Home and the splash), F47 (the spoken card intros). All are merged; `develop` at `7a97faa` was merged into this branch.
- **Decisions source:** [F34](F34-non-reader-pivot.md) («Animated video & splash»), and the section «فيديو الأنيميشن والـ Splash» of the Claude Doc linked there, which holds the scene list.
- **Progress:** 14 / 14 (T09 cancelled, T11 changed; T03 and T05 redone for the approved film)

## Why this feature exists

The app is for people who cannot read, so nothing written can teach them how to use it. Since F46 the first launch goes straight to Home, «شوف إزاي» on Home and the «؟» buttons are drawn but do nothing, and nothing in the app says that a paper can be shared from WhatsApp.

At the end of F43:

1. «شوف إزاي» on Home plays the whole video. It never plays by itself: the app opens as it does today.
2. *(Dropped on 2026-12-28: the first launch playing it once, and the «؟» clips. «؟» left both pages.)*

## The look

- **Since 2026-12-28 the film plays inside a card over the dimmed Home** ([card-mockup.png](../design/F43-film/card-mockup.png), approved by the owner): the title and ✕ above it, a pause button and a line that fills from the right below it. The film itself did not change.
- One continuous film, 50 s, that looks like a recording of a phone: the app fills the film. No table, no phone frame, no scene marks, no zoom on the paper, no ring around a press; the pressed button itself looks pressed.
- The film starts on Home, because the app's own splash opens straight onto it, and ends on the press of «شوف إزاي». No logo at either end.
- Pages push each other; after the photo is taken it lands in its place on the crop page; in the explanation the lit card rises a little and the rest dim; the WhatsApp notification comes down with a small bounce; «شوف إزاي» pulses twice.
- Soft sounds for the shutter, the notification and the presses. No music.
- The voice teaches the steps; it does not read the paper out.
- WhatsApp is drawn by us to look real. The sender is «يوسف عبد الكريم» (the owner's choice). Every paper is invented.
- No faces, no characters, no cartoon.

## Decisions

| # | Decision |
|---|---|
| **D1** | **The scenes are Flutter animation inside the app, not a video file.** It costs little size, needs no new package, stays sharp, follows the chosen voice, and a clip is simply one of the scenes. The risk is dropped frames on a weak phone, so T04 proves one scene on the RMX2001 before the rest is built. If it fails there, the fallback is a rendered silent video file with the same voice lines. |
| **D2** | **The film never plays by itself** (owner, 2026-12-28). It opens only when the user presses «شوف إزاي» on Home; the launch stays as it is. This replaces the earlier decision to play it once on the first launch, so no "seen" flag is needed. |
| **D3** | **The splash is not part of this feature.** F46 closed it. |
| **D4** | **There is one film.** «شوف إزاي» on Home plays it. The two scenes that only the longer video had (the player, and مستنداتي) are gone. |
| **D5** | **No line names a button by its text.** Someone who cannot read cannot find «كمّل» (owner, 2026-11-14, F37). A line says where the button is, or the touch mark shows it. |
| **D6** | **The voice is the app's own**, generated in both voices by `supabase/tools/generate-fixed-lines.ts`, and it follows the voice chosen in Settings. |
| **D7** | **The film is the approved one** (owner, 2026-12-28), described above. |
| **D8** | **WhatsApp looks like the real WhatsApp, drawn by Claude** (owner, 2026-12-27), not a screenshot of anyone's chat. |
| **D9** | **No «تخطّي».** ✕ in the corner of the card closes the film, and so does Back (owner, 2026-12-28; it replaces the small «تخطّي» at the top). A touch on the film, or the button under it, pauses and resumes. The button is dark and square so that it is not taken for the round teal one the film itself shows. |
| **D11** | **«؟» is gone from the crop and result pages** (owner, 2026-12-28): the film belongs to Home only. The pictures of both pages in the film were taken again without it. |
| **D10** | **The gallery row of Home is not in the film,** to keep it short. |

D1 was proposed to the owner and not objected to. D4 follows from the approved film; he was told when it was written here.

## The film, step by step

`VideoScene` holds these steps with their lines and lengths. The exact times of every press and motion are in [timeline.json](../design/F43-film/tools/timeline.json); the first 1.25 s and everything after the last press are cut.

| # | On the screen | Line | «؟» |
|---|---|---|---|
| 1 | Home | التطبيق ده بيقرالك أي ورقة، ويشرحهالك بالصوت. | |
| 2 | Home; the camera tile is pressed | عشان تصوّر الورقة، افتح الكاميرا من هنا. | |
| 3 | The camera with a slight hand movement; the shutter | حط الورقة قدامك، وصوّرها. | crop |
| 4 | The photo lands on the crop page; the big button | ودوس على الزرار الكبير اللي تحت. | crop |
| 5 | The waiting page | استنى شوية، التطبيق بيقرا الورقة. | |
| 6 | The result; the card «شرح الورقة» | وبعدها هيشرحلك هنا الورقة دي بتقول إيه. | result |
| 7 | «أعمل إيه؟» | وهنا تعمل إيه. | result |
| 8 | «ميعاد» | وهنا الميعاد. | result |
| 9 | «خلي بالك» | وهنا بيقولك على الحاجات اللي لازم تخلي بالك منها. | result |
| 10 | «تكلم مين» | وهنا تكلّم مين لو عايز تسأل عن حاجة. | result |
| 11 | «تروح فين» | وهنا العنوان. | result |
| 12 | A WhatsApp notification → the chat → the photo | ولو جاتلك ورقة على واتساب، افتح الصورة. | |
| 13 | The three dots → share → ورقتي → crop → waiting → the bill explained | ودوس مشاركة، واختار ورقتي. | |
| 14 | Home; «شوف إزاي» pulses and is pressed | ولو نسيت خطوة من الخطوات، اضغط هنا. | |

The stills of every page are in `docs/design/F43-film/stills`, and the scripts that made the film in `docs/design/F43-film/tools` (their paths point at a temporary folder; they are a record, not a build step).

**Not confirmed:** the place of «مشاركة» inside WhatsApp (the photo's three dots). The owner watched the film three times and did not correct it.

## What the code showed (2026-12-27)

1. **A new stored flag is needed,** "the first-launch video was seen". F46 removed the onboarding page and its gate; the old `onboardingSeen` row of people who update must not be read as having seen this video (D2).
2. **The end and the skip must both set the flag,** or the video plays at every launch. *(1 and 2 are no longer needed: the film does not play on the first launch, D2.)*
3. **`VoiceLine` is tested both ways** against `F37-voice-lines.md`, so each new line needs its row, its enum value and both sound files in the same commit.
4. **Four controls are drawn as disabled:** `HowToCard` and `HowToButton` on Home, `PaperHelpButton`, and the crop screen's `_CircleButton` with `onTap: null`. Home shows the card before the first paper and the small button after it.
5. **The crop and result screens speak by themselves.** A clip opened from «؟» has to stop that voice first, and say what happens to it when the clip closes.

## Scope fence: not in this feature

| Not here | Where it goes |
|---|---|
| The share sheet itself | F45, done |
| The splash | F46, done |
| Marketing videos for social media | not part of the app |
| Reminders and Settings screens | unchanged |
| iOS | after the pivot; kept compiling |

## How every task is run

1. Implement. No comments in code.
2. Gate: `dart format .`, `flutter analyze`, the tests of the touched files. Read the counter lines; exit code 0 is not a pass. The full `flutter test` runs at each phase end, with `--concurrency=2`.
3. Review the diff and fix every finding before the commit.
4. One commit per task (`feat(f43): … [T##]`), pushed, with the task ticked here in the same commit.

One PR into `develop`, after the device pass.

## Tasks

### Phase 0: agree on what is seen and heard

- [x] **T01** The storyboard, then the film that replaced it: `docs/design/F43-film/approved.mp4`. *(Approved by eye, 2026-12-28.)*
- [x] **T02** The final wording of the fourteen lines, with the owner. *(Approved, 2026-12-28.)*

### Phase 1: prove it on the phone

- [x] **T03** The approved lines in both voices. *(Fourteen lines, 14 to 27 in the table; none of the older ones is reused. The files of the approved film come out of the generator byte for byte. «واتساب» has a spoken form of its own in `SPOKEN_FORMS`, because no spelling gives the sound the owner approved. The size guard of the fixed lines went from 400 to 420 KB for each voice; the male voice takes 402.)*
- [x] **T04** Scene 1 alone, with its voice, behind a development-only entry. Measured on the RMX2001: frames per second and late frames. **Stop: D1 stands or falls here.** *(D1 stands. The numbers are below.)*

### Phase 2: the video

- [x] **T05** The player. *(In `lib/features/intro_video`. A step ends when both its line and its motion have ended; a line that cannot be played leaves the motion to time it. Skip and Back end the film. Leaving the app pauses it, and coming back resumes it unless the user had paused it. Reduced motion shows still frames with the same voice. Redone on 2026-12-28 for D9: full screen, no marks, no fades. The pictures come through `sceneBuilder`, a function of the step and its progress. Not in the injection modules yet.)*
- [x] **T06** The pictures of the film as assets, from the app's real pages at the phone's full sharpness, one tall picture for the result page, and the photo and WhatsApp pages. Total size written here. Then steps 1 to 5: Home, the camera, the photo landing, the waiting page, and the pages pushing each other. *(23 pictures, 934 KB in all, cut by `tools/app_pictures.py` from the shots of `tools/app_capture.dart.txt`. The film is one painter in `presentation/film`, a function of the film's second, with the numbers of `film.py`. Only the pictures of the step on screen and the next one are held in memory. How it meets the phone is written under "The film on the phone".)*
- [x] **T07** Steps 6 to 11: the result page scrolling, the lit card rising and the rest dimming. *(One tall picture of the cards and one of the same cards lit; the lit card is cut from the second. The marks at the top grow from their middle, not from the right, because the app's own page does that.)*
- [x] **T08** Steps 12 to 14: the notification, WhatsApp, the share sheet, the bill, and Home. The soft sounds. Frame times on the RMX2001, as in T04. **Stop: the owner compares it with the approved film on his phone.** *(Approved on his phone, 2026-12-28. The sounds are three small files of 60 KB in all, made by `tools/app_sounds.py` with the numbers of `film.py`.)*

### Phase 3: where it plays

- [x] **T09** Cancelled by the owner on 2026-12-28: the film does not play on the first launch (D2).
- [x] **T10** `HowToCard` and `HowToButton` on Home play the film, in the card of D9. *(The route `/how-to` lies over Home without covering it, so Home does not notice it left the screen: opening the film stops the voice of the last paper itself.)*
- [x] **T11** Changed by the owner on 2026-12-28: «؟» was removed from the crop and result pages instead of playing clips (D11).

### Phase 4: the close

- [x] **T12** Moved to F46 and done there: the splash.
- [x] **T13** The full gate, then a review of the whole branch. *(The app grew from 84.04 to 85.54 MB, dev release for arm64: 1.5 MB. The review found three things, all fixed: the phone could turn its screen off in the middle of the film, so the film now holds it on while it plays; a film whose pictures fail to load could close the page twice; a comment in the router had moved off its route.)*
- [x] **T14** The device pass on the RMX2001, then one PR. *(The table is below.)*

## The film on the phone

- **The film is drawn for 360 × 800, and the card shows it from 28 down:** the strip above that held the drawn status bar and «تخطّي», and nothing else. The card is as tall as the phone allows, and the film keeps its shape in it.
- **To compare it with the approved film,** paint `paintFilm` at a second and put it beside the same second of `approved.mp4` (the video starts at second 1.25 of the film's time).

### Measured on the RMX2001 (T08, 2026-12-28)

Measured full screen, before the card, by `tool/intro_video_probe.dart`; it is in the history at `c33a74c`.

| | First run (female, with screenshots) | Second run (male) |
|---|---|---|
| Frames a second | about 60 | about 60 |
| Late frames, from step 2 to the end | 8 in 2,691 | 9 in 2,711 |
| Slowest build | 9.6 ms | 8.5 ms |
| Slowest raster | 54.7 ms, opening the WhatsApp photo step | 33.2 ms, the same step |

- In the second run most late frames are one at the change from a step to the next, where the new step starts one frame later.
- A gap of 0.1 to 0.24 s was seen before «ميعاد», «تكلم مين» and «تروح فين»: the motion of a step ended before its line, so the film stood still until the line was over.

### The device pass (T14, 2026-12-28)

| What | Result |
|---|---|
| The app opens on Home, the film does not open by itself | passed |
| «شوف إزاي», pause and resume, ✕, Back, the end of the film | passed |
| The screen is held on while the film plays, and let go on pause, on leaving, and on closing | passed, read from the phone's own list of wake locks |
| Leaving the app in the middle and coming back | passed, the film goes on from its place |
| The largest text and High Contrast together, in the male voice | passed |
| Both voices and the soft sounds | heard and approved by the owner |
| The result page without «؟» | passed |
| A first launch on a clean phone, and an update over a published build | not run on the phone; `how_to_journey_test` covers a first launch |
| Reduced motion | not run on the phone, which refuses the setting from the computer; covered by tests |
| A call arriving in the middle | not run |

On iOS nothing holds the screen on yet: the channel `com.war2aty.app/screen_wake` has no side there.

## Scene 1 on the phone (T04, RMX2001, 2026-12-27)

`tool/intro_video_probe.dart` is an entry point of its own, so nothing of it is in the app. It plays the scene six times with its voice, in both voices by turns, and prints the frame times:

```
flutter build apk --release --flavor dev -t tool/intro_video_probe.dart --target-platform android-arm64
```

| | Result |
|---|---|
| Frames | 190 or 191 in 3.2 s, about 60 a second |
| Dropped frames | 0 in all six runs, the first run after the launch included |
| Slowest build | 2.8 ms in the first run, 0.9 ms after it |
| Slowest raster | 14.5 ms in the first run, 8.2 ms after it |

- The phone reports 90 Hz but draws this at 60, so the time allowed for a frame is taken from the frames themselves, not from the reported rate.
- The log of the phone keeps only 256 KB and loses the first runs; stream it to a file while the probe plays.
- These measurements are of the first version of scene 1; that scene, its pictures and the probe left the code with the storyboard, and are in the history at `6a85c23`. The letter was a picture of its own (`assets/images/intro_video/letter.webp`, 57 KB, rendered from `F46-letter.html`) on a separate table (23 KB), so its print stays sharp when the camera is close.
