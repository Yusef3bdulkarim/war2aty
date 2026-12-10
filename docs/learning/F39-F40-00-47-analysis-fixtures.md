# T47 · Delete the dead `assets/fixtures/analysis/` fixtures

**Branch:** feature/capture-and-result  
**Gate:** format 809 files, 0 changed · analyze 0 errors 0 warnings 13 info (pre-existing) · `release_build_guards_test` 9/9 · full suite 3230 pass / 25 fail (baseline: shell, reminders_scan_routing, manual_reminder_seed_routing, app_failure, paper_failure_screen) · `flutter build apk --flavor prod --debug` built; the APK has 0 `fixtures` entries and keeps all 12 voice lines

---

## What was deleted

- `assets/fixtures/analysis/` — 6 canned analyze-document JSON files (appointment, exam, government, invoice, partial, unsupported)
- `pubspec.yaml` — the asset entry and its two comment lines
- `android/app/build.gradle.kts` — the F27-T13 / M4 prod asset strip: `prodAssetStripTasks`, its `doLast` delete, and the second `gradle.taskGraph.whenReady` that failed the build when no `copyFlutterAssetsProd*` task matched
- `test/app/release_build_guards_test.dart` — the `dev-only fixtures stay out of the prod bundle (M4)` group (3 tests) and the M4 bullet in the file header

## Why

- The only reader, `MockAnalysisRemoteDataSource`, was deleted in T44; nothing in `lib/` or `test/` loads the JSON files any more
- They were still bundled into every dev build, and the prod build needed Gradle code just to strip them back out
- Once the files are gone the strip has nothing to protect, so the strip and its guard test go with them (the owner decided this in this session)

## What stays, and why

- All 9 `core/widgets/result_*` widgets plus `partial_result_banner`: `DocumentDetailsScreen` still uses every one of them (`result_date_row` and `result_section_heading` through other result widgets); the earlier handoff `F39-F40-00-47-result-strings-sweep.md` reached the same result
- The H7 key gate: it has its own `gradle.taskGraph.whenReady` (build.gradle.kts line 82), separate from the one that was deleted; its 4 tests still pass
- `test/support/analysis_fixtures.dart`: Dart fixtures used by 5 tests; it never read the JSON assets
- `test/support/fixtures/explain_invoice.json`: the journey-test fixture, not an asset

## Findings from self-review

- 0 code findings
- Review (Opus): `docs/BUILD.md` and `supabase/README.md` still described the fixtures, the prod strip and `USE_MOCK_ANALYSIS`; both updated
- The T49 "Order" note in the task file said "7 of the 9 `core/widgets/result_*` widgets are still on disk and dead"; corrected, none are dead
