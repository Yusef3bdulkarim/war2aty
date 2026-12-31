# War2aty — Feature Task Index

This folder holds the **task breakdown for every feature**, one file per feature.
The master specification is [`../.claude/doc/war2aty_product_engineering_master_plan.md`](../../.claude/doc/war2aty_product_engineering_master_plan.md).

## How to use
- Reference tasks as **"task N of feature XX"** → task `FXX-T0N` inside that feature's file.
- Task IDs are **per-feature** (`F00-T01`, `F01-T03`, …).
- **Rule:** when a task is completed, its row is marked **DONE** in the feature file **before** starting the next task.

## Status legend
`TODO` · `WIP` · `DONE` · `BLOCKED`

## Feature files

| Code | Feature | File | Branch | Milestone | Tasks |
|---|---|---|---|---|---|
| F00 | Foundation | [F00-foundation.md](F00-foundation.md) | `feature/project-setup` | M0–M1 | 17 |
| F01 | Bootstrap & identity | [F01-bootstrap-identity.md](F01-bootstrap-identity.md) | `feature/app-bootstrap` | M2/M4 | 10 |
| F02 | Onboarding & Home | [F02-onboarding-home.md](F02-onboarding-home.md) | `feature/onboarding-home` | M2 | 11 |
| F03 | Capture & review | [F03-capture-review.md](F03-capture-review.md) | `feature/scan-to-text` | M2 | 10 |
| F04 | Local OCR | [F04-local-ocr.md](F04-local-ocr.md) | `feature/scan-to-text` | M2 | 13 |
| F05 | Analysis contract + mock | [F05-analysis-contract.md](F05-analysis-contract.md) | `feature/analysis-contract` | M3 | 9 |
| F06 | Backend + Groq | [F06-backend-groq.md](F06-backend-groq.md) | `feature/analysis-backend` | M4 | 14 |
| F07 | Analysis result | [F07-analysis-result.md](F07-analysis-result.md) | `feature/analysis-result` | M3/M5 | 14 |
| F08 | Saved papers | [F08-saved-papers.md](F08-saved-papers.md) | `feature/saved-papers` | M6 | 11 |
| F09 | Reminders | [F09-reminders.md](F09-reminders.md) | `feature/reminders` | M7 | 14 |
| F10 | Audio reader | [F10-audio-reader.md](F10-audio-reader.md) | `feature/audio-reader` | M8 | 8 |
| F11 | Settings & privacy | [F11-settings-privacy.md](F11-settings-privacy.md) | `feature/settings` | M8 | 12 |
| F12 | Hardening & release *(superseded by F27)* | [F12-hardening-release.md](F12-hardening-release.md) | `feature/hardening` | M9 | 12 |
| F13 | OCR provider migration | [F13-ocr-provider-migration.md](F13-ocr-provider-migration.md) | `feature/ocr-provider-migration` | post-M6 | 19 |
| F15 | Document crop | [F15-document-crop.md](F15-document-crop.md) | `feature/document-crop` | post-M9 | 12 |
| F16 | Live edge detection *(superseded by F24)* | [F16-live-edge-detection.md](F16-live-edge-detection.md) | `feature/live-edge-detection` | post-M9 | 10 |
| F18 | AI provider fallback | [F18-ai-provider-fallback.md](F18-ai-provider-fallback.md) | `feature/ai-provider-fallback` | post-F17 | 10 |
| F19 | Offline first launch | [F19-offline-first-launch.md](F19-offline-first-launch.md) | `feature/offline-first-launch` | post-M9 | 3 |
| F21 | Result screen refinement | [F21-result-screen-refinement.md](F21-result-screen-refinement.md) | `feature/result-screen-refinement` | post-F20 | 16 |
| F22 | Analysis wait screen | [F22-analysis-wait-screen.md](F22-analysis-wait-screen.md) | `feature/analysis-wait-screen` | post-F21 | 15 |
| F23 | Failure screens redesign | [F23-failure-screens-redesign.md](F23-failure-screens-redesign.md) | `feature/failure-screens-redesign` | post-F22 | 14 |
| F24 | Camera redesign | [F24-camera-redesign.md](F24-camera-redesign.md) | `refactor/remove-live-edge-detection` → `feature/camera-redesign` | post-F23 | 19 |
| F25 | Reminder notifications | [F25-reminder-notifications.md](F25-reminder-notifications.md) | `feature/reminder-notifications` | post-F24 | 9 |
| F26 | Top bars, floating SnackBar, quota hint | [F26-bars-and-snackbar.md](F26-bars-and-snackbar.md) | `feature/ui-polish-bars-snackbar` | post-F25 | 5 |
| F27 | Production readiness | [F27-production-readiness.md](F27-production-readiness.md) | `feature/production-readiness` | post-F25 | 28 |
| F28 | Splash redesign | [F28-splash-redesign.md](F28-splash-redesign.md) | `feature/splash-redesign` | post-F27 | 9 |
| F29 | Reminders empty state + empty-state shadows | [F29-reminders-empty-state.md](F29-reminders-empty-state.md) | `feature/reminders-empty-state` | post-F28 | 15 |
| F30 | Reading aloud — errors, delay, mixed Arabic/English | [F30-reading-aloud.md](F30-reading-aloud.md) | `fix/reading-aloud` | post-F29 | 22 |
| F31 | Voice sample says what the app does, and can be stopped | [F31-voice-sample-and-stop.md](F31-voice-sample-and-stop.md) | `feature/voice-sample-and-stop` | post-F30 | 4 |
| F32 | Release `1.0.1+2` — the first update to a published app | [F32-release-1.0.1.md](F32-release-1.0.1.md) | `release/1.0.1` | post-F31 | 16 |
| F33 | The Android 12+ splash icon, at the size the platform actually draws | [F33-splash-icon-android12.md](F33-splash-icon-android12.md) | `release/1.0.2` | post-F32 | 10 |
| F34 | The non-reader pivot — the decisions record, not a task list | [F34-non-reader-pivot.md](F34-non-reader-pivot.md) | `feature/non-reader` | post-F33 | — |
| F35 | Groundwork and safe removals | [F35-groundwork-and-removals.md](F35-groundwork-and-removals.md) | `feature/non-reader` | post-F33 | 19 |
| F36 | Server — `explain-document` | [F36-server-explain-document.md](F36-server-explain-document.md) | `feature/explain-document` | post-F35 | 21 |
| F37 | Voice spine — Gemini Live *(superseded by F42)* | [F37-voice-spine.md](F37-voice-spine.md) | `feature/voice-spine` | post-F36 | 21 |
| F39+F40 | Capture flow and result screen | [F39-F40-capture-and-result.md](F39-F40-capture-and-result.md) | `feature/capture-and-result` | post-F38 | 52 |
| F41 | Home and مستنداتي | [F41-home-and-documents.md](F41-home-and-documents.md) | `feature/home-and-documents` | post-F42 | 27 |
| F42 | The on-device Egyptian voice | [F42-on-device-egyptian-voice.md](F42-on-device-egyptian-voice.md) | `feature/on-device-voice` | post-F39+F40 | 36 |
| F43 | The teaching video | [F43-video-and-splash.md](F43-video-and-splash.md) | `feature/video-and-splash` | post-F41 | 14 |
| F45 | Share a paper from WhatsApp | [F45-share-from-whatsapp.md](F45-share-from-whatsapp.md) | `feature/share-from-whatsapp` | post-F46 | 9 |
| F47 | The voice says what each card is | [F47-spoken-card-intros.md](F47-spoken-card-intros.md) | `feature/spoken-card-intros` | post-F45 | 1 |
| F48 | Free models that keep the explanation running | [F48-explain-providers.md](F48-explain-providers.md) | `feature/explain-providers` | post-F43 | 13 |
| F49 | A shorter Settings page | [F49-settings-trim.md](F49-settings-trim.md) | `feature/settings-trim` | post-F51 | 5 |
| F50 | Two spoken lines removed, no tashkeel on screens | [F50-quiet-guidance.md](F50-quiet-guidance.md) | `feature/quiet-guidance` | post-F48 | 3 |
| F51 | A Telegram message to the owner when the day runs out | [F51-owner-alerts.md](F51-owner-alerts.md) | `feature/owner-alert` | post-F50 | 3 |
| F52 | The update page | [F52-update-page.md](F52-update-page.md) | `feature/update-page` | post-F49 | 4 |
| F44 | Release 1.1.0 | [F44-release-1.1.0.md](F44-release-1.1.0.md) | `release/1.1.0` | all of F35 to F52 | 25 |

**Total: 644 tasks across 47 features.**

F34 holds the pivot's decisions; its own T01–T39 are superseded by features
F35–F44, listed in F34 § "Amendments (2026-11-08)". F39 and F40 are built
together and share one task file. F38's task file exists but has no row here
yet, so its tasks are not in the total. The total is the sum of the Tasks
column; the stated figure had drifted 39 short since F35-T03, which subtracted
F34's 39 tasks that had never been counted. Each later feature gets a task file
when its turn comes.
F36 and F37 were planned to run in parallel, since neither touches the UI and
they share no code; in the event F36 landed first, and `feature/voice-spine` is
cut from `develop` after PR #41, so F37's tree carries both.

## Critical path
`F00 → F03 → F04 → F05 → F06 → F07` (sequential). F02/F08/F09/F10/F11 hang off F07 and parallelize. F13 depends on F04/F06 (already shipped) and can proceed independently of F08/F09/F10/F11. F15 depends on F03/F13 (both already shipped) and touches the capture/preview screens and the perspective-correction step in place. F16 branches off F15 and is purely additive — it changes what the camera guide *shows*, never what the capture keeps, so it can be dropped without affecting the pipeline — and F24 Phase 1 did drop it (2026-10-03): F16 is superseded and the camera is a plain camera again. (`doclens` perspective correction was removed on 2026-09-30 — see F15 locked decision #4; the user's own crop on the preview screen is the only crop.) F18 depends on F06 only (the `AiAnalysisProvider` seam) and is orthogonal to the OCR line of work — it changes which AI provider classifies the text, never how the text is read. F19 is a bug fix on F01's launch sequence — it depends on nothing in flight and touches no screen, so it can land at any time.
