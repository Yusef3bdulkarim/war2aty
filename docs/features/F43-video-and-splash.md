# F43 · The video, the «؟» clips and the splash

- **Status:** in progress. The owner approved the storyboard and the lines on 2026-12-27.
- **Branch:** `feature/video-and-splash`, cut from `develop` at `6d894bd` (the PR #49 merge).
- **Depends on:** F39+F40 (crop, result), F41 (مستنداتي), F42 (the voices and the line generator), F45 (sharing from WhatsApp), F46 (Home and the splash), F47 (the spoken card intros). All are merged; `develop` at `7a97faa` was merged into this branch.
- **Decisions source:** [F34](F34-non-reader-pivot.md) («Animated video & splash»), and the section «فيديو الأنيميشن والـ Splash» of the Claude Doc linked there, which holds the scene list.
- **Progress:** 6 / 14

## Why this feature exists

The app is for people who cannot read, so nothing written can teach them how to use it. Since F46 the first launch goes straight to Home, «شوف إزاي» on Home and the «؟» buttons are drawn but do nothing, and nothing in the app says that a paper can be shared from WhatsApp.

At the end of F43:

1. The first launch plays a short video once, after the splash.
2. «شوف إزاي» on Home plays the whole video.
3. «؟» on the crop and result screens plays the scenes about that screen.

## The look

- The paper is a real sheet with real print, not an icon.
- The app's screens are its own screens, with a touch mark that shows where to press.
- WhatsApp's screens are drawn by us to look like the real ones, with an invented name and paper.
- The earlier idea of lines turning into a waveform is dropped (D7).
- No faces, no characters, no cartoon, no teal-gradient icon look (the owner's standing taste).

## Decisions

| # | Decision |
|---|---|
| **D1** | **The scenes are Flutter animation inside the app, not a video file.** It costs little size, needs no new package, stays sharp, follows the chosen voice, and a clip is simply one of the scenes. The risk is dropped frames on a weak phone, so T04 proves one scene on the RMX2001 before the rest is built. If it fails there, the fallback is a rendered silent video file with the same voice lines. |
| **D2** | **The first launch plays scenes 1–8 by itself, once,** after the splash, with a way to skip; then Home. People who update see it once too. It does not play over a launch that opens a shared paper, a reminder or a recovered photo: it waits for the next ordinary launch. |
| **D3** | **The splash is not part of this feature.** F46 closed it. |
| **D4** | **The WhatsApp scene is in the first launch and in the whole video,** right after the explanation. |
| **D5** | **No line names a button by its text.** Someone who cannot read cannot find «كمّل» (owner, 2026-11-14, F37). A line says where the button is, or the touch mark shows it. |
| **D6** | **The voice is the app's own**, generated in both voices by `supabase/tools/generate-fixed-lines.ts`, and it follows the voice chosen in Settings. |
| **D7** | **Scene 1 is a real paper with the camera moving closer** and its print stays clear all the time (owner, 2026-12-27). No waveform. |
| **D8** | **WhatsApp looks like the real WhatsApp, drawn by Claude** (owner, 2026-12-27), not a screenshot of anyone's chat. |
| **D9** | **«شوف إزاي» is taught at the end of the first launch only.** Whoever watches the whole video has already pressed it. |
| **D10** | **The gallery row of Home is not in the video,** to keep it short. |

D7 and D8 are the owner's words. D2, D4, D9 and D10 were proposed to him on 2026-12-27; he answered the list without objecting to them. D1 is Claude's proposal; T04 measured it on the phone and it stands.

## Scenes and lines

| # | Scene | Line | First launch | Whole video | «؟» |
|---|---|---|---|---|---|
| 1 | A real paper on a table; the camera moves closer; the print stays clear | معاك ورقة ومش عارف فيها إيه؟ | yes | yes | |
| 2 | Home; the touch mark presses the photo card | دوس على الكاميرا الكبيرة. | yes | yes | |
| 3 | The camera over the paper; the photo is taken | حط الورقة قدامك وصوّرها. | yes | yes | |
| 4 | The crop screen; the touch mark presses the big button | الورقة جاهزة. دوس على الزرار الكبير اللي تحت. | yes | yes | crop |
| 5 | The waiting screen | استنى شوية، أنا بقرا الورقة. | yes | yes | |
| 6 | The result; the cards light up one by one, then one is pressed | هتسمعني بشرحلك الورقة. ولو عايز تسمع حتة تاني، دوس عليها. | yes | yes | result |
| 7 | WhatsApp: the photo in a chat → opened → the three dots, then share → ورقتي → the crop screen | ولو الورقة جاتلك على الواتساب، افتحها، وابعتهالي كده. | yes | yes | |
| 8 | Home; the touch mark presses «شوف إزاي» | ولو نسيت حاجة، شغّل الفيديو من هنا. | yes | | |
| 9 | The player: pause, then the speed | تقدر توقفني، أو تخليني أتكلم أبطأ. | | yes | result |
| 10 | مستنداتي; a card is played | كل ورقة صوّرتها بتتحفظ هنا، وتقدر تسمعها تاني في أي وقت. | | yes | |

Scenes 4 and 5 reuse the recorded lines `crop_continue` and `waiting_reading`. Every paper shown is invented: the letter of F46.

**Not confirmed:** the steps inside WhatsApp in scene 7 (the photo's three dots, then share). No source describing them was found; the owner checks them on his phone.

## What the code showed (2026-12-27)

1. **A new stored flag is needed,** "the first-launch video was seen". F46 removed the onboarding page and its gate; the old `onboardingSeen` row of people who update must not be read as having seen this video (D2).
2. **The end and the skip must both set the flag,** or the video plays at every launch.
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

- [x] **T01** The storyboard: one picture per scene (10), in `docs/design/F43-storyboard.html`. The app's screens are rendered from its real code with the invented letter, not redrawn; WhatsApp's are drawn. *(Approved by eye, 2026-12-27.)*
- [x] **T02** The final wording of the ten lines, with the owner. *(Approved as in the table, 2026-12-27.)* The two people who test every build decide whether a line is understood.

### Phase 1: prove it on the phone

- [x] **T03** The approved lines in both voices: rows in `F37-voice-lines.md`, `VoiceLine` values, and the sound files. `crop_continue` and `waiting_reading` are reused. *(Eight new lines, 14 to 21 in the table; about 240 KB for both voices. The owner heard them the same day: «صوّرتها» and «نسيت» came out as "she", and are respelled in the table so the voice says "you".)*
- [x] **T04** Scene 1 alone, with its voice, behind a development-only entry. Measured on the RMX2001: frames per second and late frames. **Stop: D1 stands or falls here.** *(D1 stands. The numbers are below.)*

### Phase 2: the video

- [x] **T05** The scene player: an ordered list of scenes, each lasting as long as its line; pause, skip and close; the app going to the background; reduced motion shows still frames with the same voice. *(In `lib/features/intro_video`. A scene ends when both its line and its motion have ended; a line that cannot be played leaves the motion to time it. The second button, and Back on the phone, end the whole video. Leaving the app pauses it, and coming back resumes it unless the user had paused it. The voice really pauses: `FixedLinePlayer` has `pause` and `resume` now. The scenes themselves come through `sceneBuilder`, so T06 to T08 only add widgets. Not in the injection modules yet: T09 to T11 register it. Not seen on the phone yet: that comes with the scenes of T06.)*
- [ ] **T06** Scenes 2–6.
- [ ] **T07** Scenes 8, 9 and 10.
- [ ] **T08** Scene 7, with WhatsApp drawn (D8) and the steps the owner confirmed.

### Phase 3: where it plays

- [ ] **T09** The first launch: scenes 1–8 play once after the splash, for new users and for people who update; the end and the skip both set the flag. A launch by a share, a reminder or a recovered photo leaves it for the next one (D2). «حذف كل بيانات التطبيق» resets it.
- [ ] **T10** `HowToCard` and `HowToButton` on Home play the whole video (scenes 1–7, 9 and 10).
- [ ] **T11** «؟» on the crop screen (scene 4) and on the result screen (scenes 6 and 9), including what happens to the voice already speaking there.

### Phase 4: the close

- [x] **T12** Moved to F46 and done there: the splash.
- [ ] **T13** The full gate, then a review of the whole branch. The APK size before and after is written here.
- [ ] **T14** The device pass on the RMX2001: a first launch, an update over a published build, a first launch by a share from WhatsApp, Large Text, High Contrast, reduced motion, both voices, and a call arriving in the middle. Then one PR.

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
- The letter is a picture of its own (`assets/images/intro_video/letter.webp`, 57 KB, rendered from `F46-letter.html`) on a separate table (23 KB), so its print stays sharp when the camera is close.
