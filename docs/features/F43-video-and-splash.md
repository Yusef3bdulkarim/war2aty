# F43 · The video, the «؟» clips and the splash

- **Status:** paused on 2026-12-27 by the owner. The design of Home and of the splash comes first (F46), then F45, then this feature. A draft of T01 is in `docs/design/F43-storyboard.html`: scenes 1 and 8 are drawn, the other eight wait for screenshots of the new screens.
- **Branch:** `feature/video-and-splash`, cut from `develop` at `6d894bd` (the PR #49 merge).
- **Depends on:** F39+F40 (crop, result), F41 (Home, مستنداتي), F42 (the voices and the line generator). Scene 8 shows F45, see D4.
- **Decisions source:** [F34](F34-non-reader-pivot.md) («Animated video & splash»), and the section «فيديو الأنيميشن والـ Splash» of the Claude Doc linked there, which holds the scene list.
- **Progress:** 0 / 14

## Why this feature exists

The app is for people who cannot read, so nothing written can teach them how to use it. Today the first launch shows a written page, and the video circle on Home and the «؟» buttons are drawn but do nothing (F39 D6, F41 D9).

At the end of F43:

1. The first launch plays a short video instead of `OnboardingScreen`.
2. The circle on Home plays the whole video.
3. «؟» on the crop and result screens plays the scenes about that screen.
4. The app opens on a short animated splash built from the same idea.

## The idea: the lines become sound

The printed lines of a paper move and turn into the waveform of the player. It opens the video, it is the splash, and it says what the app does without a word.

- The paper looks like a real sheet with real print, not an icon.
- The screens are the app's own screens, with a touch mark that shows where to press.
- No faces, no characters, no cartoon, no teal-gradient icon look (the owner's standing taste).

## Decisions

| # | Decision |
|---|---|
| **D1** | **The scenes are Flutter animation inside the app, not a video file.** It costs little size, needs no new package, stays sharp, follows the chosen voice, and a clip is simply one of the scenes. The risk is dropped frames on a weak phone, so T04 proves one scene on the RMX2001 before the rest is built. If it fails there, the fallback is a rendered silent video file with the same voice lines. |
| **D2** | **The first launch plays scenes 1–6 only** (about half a minute), with a way to skip. The whole video plays from the circle on Home. |
| **D3** | **The splash takes about one second, and never holds back an app that is ready.** F34 said two seconds; F28 removed every minimum display time because the launch should be as short as its work. Frames were dropped during an animated splash before (F27-P01), so it is measured on the phone. |
| **D4** | **The WhatsApp scene (8) is in the video** (owner, 2026-12-27), because the update is not released until every feature is finished. It is drawn from F45's real flow, so it is built after F45, or checked against it before F44. |
| **D5** | **No line names a button by its text.** Someone who cannot read cannot find «كمّل» (owner, 2026-11-14, F37). A line says where the button is, or the touch mark shows it. F34's drafts for scenes 4 and 8 change for this reason. |
| **D6** | **The voice is the app's own**, generated in both voices by `supabase/tools/generate-fixed-lines.ts`, and it follows the voice chosen in Settings. |

D1, D2 and D3 are Claude's proposals. The owner was shown all four points and changed only the WhatsApp one, so they stand unless he says otherwise when he sees the storyboard.

## Scenes and draft lines

| # | Scene | Line (draft) | First launch | «؟» |
|---|---|---|---|---|
| 1 | A printed paper; its lines are hard to make out, then start to move | معاك ورقة ومش عارف فيها إيه؟ | yes | |
| 2 | Home; the touch mark presses the big shutter | دوس على الكاميرا الكبيرة. | yes | |
| 3 | The phone over the paper; the photo is taken | حط الورقة قدامك وصوّرها. | yes | |
| 4 | The crop screen; the touch mark presses the big button | دوس على الزرار الكبير اللي تحت. | yes | crop |
| 5 | The waiting screen | استنى شوية وأنا بقراها. | yes | |
| 6 | The result; the lines become the waveform and the cards light up one by one | هتسمعني بشرحلك الورقة. ولو عايز تسمع حتة تاني، دوس عليها. | yes | result |
| 7 | The player: pause, then the speed | تقدر توقفني، أو تخليني أتكلم أبطأ. | | result |
| 8 | A photo in WhatsApp → share → ورقتي → the crop screen | لو الورقة جاتلك على الواتساب، دوس على علامة المشاركة واختارني. | | |
| 9 | مستنداتي; a card is played | كل ورقة صوّرتها بتتحفظ هنا، وتقدر تسمعها تاني في أي وقت. | | |
| 10 | Home; the touch mark presses the video circle | ولو نسيت حاجة، الفيديو ده هنا على طول. | | |

Scene 4 already has a recorded line (`crop_continue`) and scene 5 has `waiting_reading`; T03 decides whether they are reused. Every paper shown is invented.

## What the code showed (2026-12-27)

1. **People who update never see the first-launch video on their own.** `HasSeenOnboarding` is already true for them. They have the circle on Home, whose green ring stays until the video has been watched once (F34). This needs a stored "watched" flag, which does not exist yet.
2. **`OnboardingCubit.complete()` is what opens the app after the first run.** Whatever replaces `OnboardingScreen` must call it when the video ends *and* when it is skipped, or every launch stays there.
3. **`VoiceLine` is tested both ways** against `F37-voice-lines.md`, so each new line needs its row, its enum value and both sound files in the same commit.
4. **Three buttons are drawn as disabled:** `IntroVideoCircle`, `PaperHelpButton`, and the crop screen's `_CircleButton` with `onTap: null`.
5. **The crop and result screens speak by themselves.** A clip opened from «؟» has to stop that voice first, and say what happens to it when the clip closes.

## Scope fence: not in this feature

| Not here | Where it goes |
|---|---|
| The share sheet itself | F45 |
| A "what's new" video for people who update | not asked for; the circle covers it |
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

- [ ] **T01** The storyboard: one picture per scene (10) and four frames of the splash, in `docs/design/F43-storyboard.html`. The screens come from real screenshots of the dev build with an invented paper, not from redrawn screens. **Stop: the owner approves it by eye.**
- [ ] **T02** The final wording of the ten lines, with the owner. The two people who test every build decide whether a line is understood.

### Phase 1: prove it on the phone

- [ ] **T03** The approved lines in both voices: rows in `F37-voice-lines.md`, `VoiceLine` values, and the sound files. Decide the reuse of `crop_continue` and `waiting_reading`.
- [ ] **T04** Scene 1 alone, with its voice, behind a development-only entry. Measured on the RMX2001: frames per second and late frames. **Stop: D1 stands or falls here.**

### Phase 2: the video

- [ ] **T05** The scene player: an ordered list of scenes, each lasting as long as its line; pause, skip and close; the app going to the background; reduced motion shows still frames with the same voice.
- [ ] **T06** Scenes 2–6.
- [ ] **T07** Scenes 7, 9 and 10.
- [ ] **T08** Scene 8, from F45's real flow (D4).

### Phase 3: where it plays

- [ ] **T09** The first launch: scenes 1–6 replace `OnboardingScreen`; the end and the skip both call `complete()`. The old page, its strings and its tests go.
- [ ] **T10** The circle on Home plays the whole video; the ring goes quiet once it has been watched to the end, and this is remembered. «حذف كل بيانات التطبيق» resets it.
- [ ] **T11** «؟» on the crop screen (scene 4) and on the result screen (scenes 6 and 7), including what happens to the voice already speaking there.

### Phase 4: the splash and the close

- [ ] **T12** Moved to F46: the owner rejected the four splash frames of the draft and wants a new design. What was here: the splash (D3), continuing from Android 12's own icon screen without a jump. Launch time and late frames measured before and after.
- [ ] **T13** The full gate, then a review of the whole branch. The APK size before and after is written here.
- [ ] **T14** The device pass on the RMX2001: a first launch, an update over a build that has seen the old page, Large Text, High Contrast, reduced motion, both voices, and a call arriving in the middle. Then one PR.
