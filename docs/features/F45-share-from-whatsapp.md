# F45 · Share a paper from WhatsApp

- **Status:** done, 9 / 9, and walked on the phone. The PR into `develop` is open; the owner merges it.
- **Branch:** `feature/share-from-whatsapp`, cut from `develop` at `27f732f` (the PR #50 merge).
- **Depends on:** F39 (Crop and the waiting screen), F46 (the splash).
- **Order after it:** F43 (the video), then F44 (the release).
- **Progress:** 9 / 9

## Why this feature exists

Papers often reach the user as a photo on WhatsApp. Today they have to save the photo, leave WhatsApp, open the app and find the photo in the gallery. With F45 they press Share in WhatsApp, choose «ورقتي», and the photo opens on Crop.

## Decisions

### Settled in F34

| # | Decision |
|---|---|
| **D1** | The app appears in the Android share sheet for **images only**. No PDF. |
| **D2** | The image opens **straight on Crop**. |
| **D3** | The app's icon must be easy to pick out in that sheet. |

### Agreed by the owner (2026-12-27)

| # | Decision |
|---|---|
| **D4** | **One image at a time.** The app explains one photo per paper, so it does not appear when several images are selected. Appearing and dropping all but the first would lose papers silently. |
| **D5** | **Android only.** iOS needs a separate Share Extension built on a Mac, and iOS has never been built (F27, B7). |
| **D6** | **No new package.** One small receiving activity and one method channel, as `MainActivity` already does for the system settings. |
| **D7** | **A share always starts from Home.** Whatever page was open is closed first, so Back never lands on an old paper or an open camera. A reminder form that was not saved is lost. |
| **D8** | **The newest share wins.** If a second image arrives while the first is still on Crop, the second replaces it, and the copy of the first is deleted. |
| **D9** | **An image that cannot be opened** shows the existing «حصلت مشكلة» page with its voice line. WhatsApp sends JPEG, so this should be rare. No new voice line is recorded. |
| **D10** | **A share while another paper is being read:** Crop opens for the new one at once. The first finishes in the background and is saved in «مستنداتي» without being spoken. After «كمّل», the new one waits for the first to finish, then is read. |
| **D11** | **A share with no internet:** the "no internet" page and its voice come before Crop, as with the camera. The image is kept, and «جرّب تاني» opens it on Crop without sharing again. |
| **D12** | **Back on Crop returns to WhatsApp**, because the user came from there and probably chose the wrong image. |
| **D13** | **The share sheet shows the app's icon and «ورقتي»**, as they are. They are looked at in the real sheet in T01 and change only if they are hard to find. |

## Scope fence: not in this feature

| Not here | Where it goes |
|---|---|
| PDF files, and several images at once | not planned |
| Teaching the user that sharing exists | F43 (the video) |
| Sharing an explanation **out** of the app | not planned |
| The Crop, waiting and result screens | unchanged |
| The privacy text | rewritten once, at the very end |

## What the code showed (2026-12-27)

1. **Sharing straight into `MainActivity` would start the app twice.** It is `singleTop`, and Android opens a share inside WhatsApp's own task. If the app is already open, that is a second `MainActivity`, with a second Flutter engine and a second connection to the database. So a small `ShareReceiverActivity` with no screen takes the share and passes it to the one `MainActivity`, whose launch mode stays as it is.
2. **A second paper is lost while the first is being read.** `PaperWaitingCubit` calls `runner.join()` first, and only starts a photo when nothing is running. The second photo is never read, and the first paper's result opens in its place. This can already happen today (Back from the waiting screen, then a new photo). Sharing makes it common, so F45 fixes it.
3. **A share during the waiting screen would lose Crop.** When the read ends, that screen calls `pushReplacement`, which replaces the page on top. If Crop was pushed over it, Crop disappears. D7 avoids this.
4. **EXIF, with the GPS position, survives every image step.** Tested with `image` 4.9.1 on an image carrying a GPS position: it is still there when a small image is sent as it is, and after the resize, crop and rotate steps the app uses. §7 forbids sending it, and `F27-T20-privacy-policy.md` says it is not sent. WhatsApp normally strips it, but a photo shared from a file manager can carry it. Not checked: whether gallery photos reach the app with their position today. The fix goes in the one step that all photos pass through (T07).
5. **The server accepts JPEG and PNG only**, and the app labels everything that is not `.png` as JPEG. Other formats (HEIC, WebP) must be converted when the share arrives.
6. **The checks before a capture (internet, service on) live in `CaptureGateCubit`**, around the camera and gallery buttons. A recovered photo skips them, and a shared one would too (D11).
7. **«جرّب تاني» with a photo in hand starts reading at once**, without Crop. A shared image that never reached Crop has to go to Crop instead.
8. **The splash already fades instead of landing on the camera tile** when a recovered photo is waiting (F46-T09). A shared image uses the same rule.
9. **Android repeats the original share** when the app is reopened from the recent apps after being killed. The same image must not open twice.
10. **`MainActivity` is exported, so any app can send it an address.** Only `content://` addresses from outside the app are accepted. A `file://` address could point at the app's own private files.

## Tasks

One commit per task, pushed, with the task ticked here in the same commit. No comments in code. Gate: `dart format .`, `flutter analyze`, and the tests of the touched files. The full `flutter test` runs at the end. Read the counter line: exit code 0 is not a pass.

### Phase 1: the door

- [x] **T01** `ShareReceiverActivity` and its `ACTION_SEND` + `image/*` filter; it passes the share to the one `MainActivity` and closes. A manifest test guards it: images only, one at a time, and no new permission. *Done when:* on the phone, sharing with the app closed, open, on the camera and in the gallery picker always leaves **one** `MainActivity` that can read the image. The look of the sheet is captured for D13. **First, because everything else depends on it.** *(Shared from the gallery of the RMX2001 with the app closed, on Home, in the gallery picker and on the camera page: one `MainActivity` every time, and it read the whole image. The icon and «ورقتي» show in the sheet and stay as they are; there the dev build is brown and the store build is dark green. That gallery draws a sheet of its own, with the app on its third page.)*
- [x] **T02** The image is copied into a private cache folder off the main thread: JPEG and PNG as they are, anything else Android can open converted to JPEG. Refused: addresses that are not `content://`, the app's own addresses, and files over 30 MB. A share replayed from the recent apps is ignored. The folder is emptied whenever the app starts, and not when a new share arrives, because a paper still being read may need its file (D10). *(The copy runs on one background thread. Transparent images become PNG, not JPEG, so dark text is not lost on black.)*

### Phase 2: from the door to Crop

- [x] **T03** `SharedImageService` in the capture feature: the interface in domain, the method channel in data, errors turned into `AppFailure`, and nothing on iOS. A test holds the channel name equal on both sides, as with the voice channel.
- [x] **T04** The opener: a shared image waits for the splash to end, then Home, then Crop (D2, D7, D8). The splash fades. A voice that is playing stops. Journey tests cover the app closed, open, and on each of camera, Crop, waiting and result. *(`SharedImageOpener` in `lib/app/share`. When a share opens the app from closed, only the internet is checked before Crop: asking the server whether the service is on left Home on screen for about two seconds. If the service is off, its page comes after «كمّل». If a photo was recovered at the same launch, the share wins and the recovered file is deleted.)*
- [x] **T05** No internet, or the service off (D11): the failure page keeps the image, «جرّب تاني» checks again and opens Crop, and leaving deletes the copy. D9 uses the same page. Back on Crop follows D12. *(Back on the failure page goes to Home, like its own button; only Back on Crop returns to WhatsApp. Found on the way: `PaperFailureScreen` asked to go Home a second time while it was already leaving, whenever it had been pushed over Home. Fixed there, for every failure page.)*
- [x] **T06** A second paper while one is being read (D10, finding 2). The first test reproduces today's bug: two photos, and the first paper's result opens for the second. *(`PaperExplainRunner.start` queues a new photo behind the one being read, and joins only when it is the same photo. If the first fails, the second is still read, and nobody is told about the first.)*
- [x] **T07** No EXIF leaves the phone (finding 4), for shared, gallery and camera photos alike. An image that carries none is not re-encoded, and a photo taken sideways still comes out upright. The first test reproduces the leak. *(Confirmed: GPS survived every step before this. `ImagePackageDownscaler` now writes a clean JPEG whenever the file carries EXIF, XMP, comments or PNG text, so it is also not in the saved copy. A format that is neither JPEG nor PNG is written as JPEG too, instead of being sent under the wrong name.)*

### Phase 3: the close

- [x] **T08** The full gate, and a review of the whole branch. *(Full run: 2704 passed, and no analyzer error or warning. An independent review found one gap: a conversion that failed half way left its partial file until the next start. Fixed after the device pass; that build was compiled and installed, but the WebP share was not repeated on it.)*
- [x] **T09** The device pass on the RMX2001: a real share from WhatsApp with the app closed and open, a second share during a read, no internet, Back from Crop, and reopening from the recent apps. Then one PR into `develop`; the owner merges it.

## The device pass (RMX2001, Android 11, 2026-12-27)

The dev release on staging, installed over the build of F46. The saved papers stayed. Every share came from the phone's own gallery, with the invented letter of F46.

**Walked, and correct:**
- The app closed: from the splash straight to Crop, with no Home in between. The app open on Home, on the camera page and in the gallery picker: one `MainActivity` every time.
- Back on Crop returns to the app the image came from.
- A second paper shared while the first was being read: both were read, one after the other, and the second one was spoken.
- No internet: the page comes before Crop, and «حاول تاني» opens the same image once the internet is back.
- Reopening from the recent apps, after leaving with Back, opens Home and not the old image.
- A WebP image opens on Crop. A broken image shows «حصلت مشكلة».

**WhatsApp itself, by the owner on the same phone:** the shared photo opened the app as it should. Back returned to WhatsApp.

**Walked later the same day:** a HEIC image was read, and its date came out right (20 January). With `explain_enabled` off on staging, the «حصلت مشكلة» page came before Crop when the app was open, and after «كمّل» when the share had opened the app. The flag was turned back on.

### After the owner tried it (the same day)

He confirmed that Back returns to WhatsApp and that the speed is good. He also saw **Home for less than a second before Crop**. The app was copying the image and checking the internet while Home was on screen, and then Crop slid over it. Now a page in Crop's own dark color covers Home at once and Crop takes its place with no motion. When the share opens the app from closed, Crop is ready under the splash before it fades. Back on that page drops the image.

Read frame by frame from a recording on the RMX2001: from closed, the splash fades into Crop and Home is never on screen. With the app open, Home is still seen for **about 0.28 s, fading into Crop**. That is Android's own picture of the app's last screen, shown whenever an app comes back to the front. Android 13 and later have a call that stops it; this phone has Android 11.

## Known risks

- **The share sheet differs between phones.** Its order, and how it shows the name and icon, belong to the phone's maker. The RMX2001 shows only one of them.
- **Passing the right to read the image** from the receiving activity to `MainActivity` has to be proven on the phone. If it fails, the receiving activity copies the image itself before it closes.
