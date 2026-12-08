# T51 · Full gate, with zero failing tests

**Branch:** feature/capture-and-result  
**Gate:** format 809 files, 0 changed · analyze 0 errors 0 warnings 13 info (pre-existing) · full suite +3255, all passed, 0 skipped · deno 1036 passed / 0 failed / 73 ignored (integration, no local stack)

---

## The 25 failures, and where they really came from

- **23 tests** (`shell_test` 18, `manual_reminder_seed_routing_test` 3, `reminders_scan_routing_test` 2): T15 wrapped the Home route in `BlocProvider<CaptureGateCubit>`; these harnesses never registered it in GetIt, so every test that opened Home threw `StateError`. Fix: register the cubit with `FakeConnectivityService()` (online) and the test's existing usage fake, the same way `paper_capture_routing_test` already did
- **1 test** (`app_failure_test`): T45 removed three local leaves from the list but left `hasLength(18)`. Fix: 15, and the test name's network count corrected from 14 to 13
- **1 test** (`paper_failure_screen_test`): `resetAt` was fixed at 2026-11-19. After that date the card rendered its "renewed" state, so the countdown label disappeared. Fix: assert `find.byType(LimitResetCard)`, which is what the test name claims; the countdown text is tested in the card's own test with an injected clock

## Counting the suite

- T49 recorded 3258 tests (3233 + 25); now 3255
- The 3 missing tests are T47's deleted M4 guard group (`dev-only fixtures stay out of the prod bundle`), committed after T49

## Docs

- `README.md`: rewritten where it described the old pipeline (on-device Tesseract, `ocr-document` + `analyze-document`, the consent gate, `doclens`, the old feature tree); separate commit
- `build.gradle.kts`: dropped "(Tesseract, OpenCV)" from an existing comment

## Left open

- In-app privacy copy (`ar_strings.dart:119`) still says the photo is read on the phone when offline; that is no longer true; owner decides the wording
- `.vscode/settings.json` gained a `java.configuration.updateBuildConfiguration` line from the IDE's Java extension: not part of this task, not committed

## Findings from self-review

- 0 code findings

## Findings from the whole-branch review (Opus, fixed)

- **New comments (CLAUDE.md §11):** the branch added comments on new members and routes; removed from 8 `lib/` files and 5 test files. Rewritten docs on rewritten members and the comments inside empty `catch` blocks stayed
- **Comments made false by the deletions:** `TesseractOcrEngine` / `OcrEngine`, `DailyUsage.onlineOcrEnabled` and `AnalysisResultScreen` were still named in 6 files; the stale part trimmed

Re-gate after the fixes: format 0 changed · analyze 0/0/13 info · `flutter test --concurrency=2` +3255, all passed

## Open for the owner before T52

- `explain-document` runs Mistral first; Mistral's API answers 402 (`bad_request`, no fallback). PR #45 fixed only `analyze-document` and is not on this branch. Swap to Groq-first and deploy to staging, or T52's explanations all fail
