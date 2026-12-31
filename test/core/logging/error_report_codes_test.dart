import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/core/logging/log_event.dart';

/// F27-T12 · The two halves of the error-code allowlist must agree.
///
/// The app decides a code in Dart (`errorCodeOf`, plus `LogCrashKind`); the
/// Edge Function decides whether to accept it in TypeScript
/// (`error-report-codes.ts`). Nothing at compile time connects the two, and a
/// disagreement is invisible in exactly the way that matters: a new
/// `AppFailure` would be reported by the app and refused by the server with a
/// 400 the sink swallows on purpose. The report would simply never arrive, and
/// the monitoring built to tell us things are broken would quietly stop
/// covering the newest failure.
///
/// So this test reads both files and compares the sets. It is the same
/// technique as the native-config guard in `native_permission_copy_test`: the
/// cheapest way to hold a contract that spans two languages in one repo.
void main() {
  /// Source with every comment line removed.
  ///
  /// Without this the extractors read comments as code: a doc comment that
  /// mentions a code in the same quoting style — `// unlike 'INTERNAL_ERROR',
  /// which is a server code` — would be extracted as if the app could report
  /// it, and this guard would start demanding entries for codes that do not
  /// exist. It would fail loudly rather than silently, but it would be failing
  /// about the wrong thing, and a test nobody trusts is a test nobody keeps.
  String withoutComments(String source) => source
      .split('\n')
      .where((line) {
        final trimmed = line.trimLeft();
        return !trimmed.startsWith('//') && !trimmed.startsWith('*');
      })
      .join('\n');

  /// Every code `errorCodeOf` can return, read from its source.
  ///
  /// Every quoted upper-case literal in the file, not only the ones directly
  /// after a `=>`: since F30-T08 a leaf can answer with a code carried on the
  /// failure (`code?.logCode ?? 'TTS'`), and an extractor that only read the
  /// arrow would have quietly stopped seeing the fallback. Those carried
  /// codes are a closed enum of their own, read below.
  Set<String> dartFailureCodes() {
    final source = withoutComments(
      File('lib/core/logging/error_code.dart').readAsStringSync(),
    );
    final carried = withoutComments(
      File('lib/core/audio/tts_error_code.dart').readAsStringSync(),
    );

    return RegExp(
      r"'([A-Z][A-Z0-9_]*)'",
    ).allMatches('$source\n$carried').map((m) => m.group(1)!).toSet();
  }

  /// Every code `LogCrashKind` can produce.
  Set<String> dartCrashCodes() {
    final source = withoutComments(
      File('lib/core/logging/log_event.dart').readAsStringSync(),
    );
    final enumBody = RegExp(
      r'enum LogCrashKind \{(.*?)\n\}',
      dotAll: true,
    ).firstMatch(source);

    expect(enumBody, isNotNull, reason: 'LogCrashKind was renamed or removed');

    return RegExp(
      r"'([A-Z][A-Z0-9_]*)'",
    ).allMatches(enumBody!.group(1)!).map((m) => m.group(1)!).toSet();
  }

  /// Every code the Edge Function accepts.
  Set<String> serverAcceptedCodes() {
    final source = withoutComments(
      File(
        'supabase/functions/_shared/reports/error-report-codes.ts',
      ).readAsStringSync(),
    );
    final listBody = RegExp(
      r'REPORTABLE_ERROR_CODES = \[(.*?)\] as const',
      dotAll: true,
    ).firstMatch(source);

    expect(listBody, isNotNull, reason: 'the allowlist was renamed or removed');

    return RegExp(
      r'"([A-Z][A-Z0-9_]*)"',
    ).allMatches(listBody!.group(1)!).map((m) => m.group(1)!).toSet();
  }

  /// Server codes this build can no longer produce, kept because a PUBLISHED
  /// build still can (F35).
  ///
  /// `report-error` answers 400 INVALID_REQUEST for any code outside its
  /// allowlist, and the app's sink swallows that 400 — so dropping a code the
  /// field still emits does not degrade reporting, it deletes it, silently,
  /// for the users most likely to be hitting the failure.
  ///
  /// F35 and F39 remove product features from the app, which removes
  /// `AppFailure` leaves with them, while 1.0.2 keeps running on real phones
  /// for as long as people take to update. Each entry below is one of those,
  /// and comes out only when the last build that can emit it is out of support.
  ///
  /// - `ANALYSIS_CONSENT_DECLINED` — the consent setting, removed in F35-T06;
  ///   1.0.2 still has the setting and still reports it when it blocks a run.
  /// - `IMAGE_QUALITY` — the capture-time quality gate, removed in F35-T16;
  ///   1.0.2 still runs the gate and still reports it when the assessment
  ///   fails.
  /// - `OCR_INIT`, `OCR`, `NO_TEXT_DETECTED` — on-device Tesseract failures,
  ///   removed in F39-T45; 1.0.x still runs Tesseract and still reports these.
  /// - `ONLINE_OCR_UNAVAILABLE` — online OCR outage, removed in F39-T45;
  ///   1.0.x still calls ocr-document and still reports this when it returns
  ///   OCR_UNAVAILABLE.
  const keptForOldBuilds = {
    'ANALYSIS_CONSENT_DECLINED',
    'IMAGE_QUALITY',
    'OCR_INIT',
    'OCR',
    'NO_TEXT_DETECTED',
    'ONLINE_OCR_UNAVAILABLE',
  };

  test('every code the app can report is one the server accepts', () {
    final client = {...dartFailureCodes(), ...dartCrashCodes()};
    final server = serverAcceptedCodes();

    expect(client, isNotEmpty);
    expect(
      client.difference(server),
      isEmpty,
      reason:
          'add these to supabase/functions/_shared/reports/'
          'error-report-codes.ts — the server would refuse them with a 400 '
          'the sink swallows, so the reports would vanish silently',
    );
  });

  test('the server accepts nothing the app cannot produce', () {
    // The other direction matters less but is still a contract: a code here
    // that no `AppFailure` maps to is dead vocabulary, and dead entries are
    // how an allowlist stops being read as a closed set.
    final client = {...dartFailureCodes(), ...dartCrashCodes()};

    expect(
      serverAcceptedCodes().difference(client).difference(keptForOldBuilds),
      isEmpty,
      reason: 'these server codes match no AppFailure or LogCrashKind',
    );
  });

  test('every code kept for old builds is still accepted by the server', () {
    // The exemption must not become a place where codes are listed and then
    // quietly dropped from the server: a code named below that the server has
    // stopped accepting is the published-app 400 this whole file exists to
    // prevent, and the test above cannot see it.
    expect(keptForOldBuilds.difference(serverAcceptedCodes()), isEmpty);
  });

  test('every stage the app can report is one the server accepts', () {
    final source = withoutComments(
      File(
        'supabase/functions/_shared/reports/error-report-codes.ts',
      ).readAsStringSync(),
    );
    final listBody = RegExp(
      r'REPORTABLE_STAGES = \[(.*?)\] as const',
      dotAll: true,
    ).firstMatch(source);
    final accepted = RegExp(
      '"([a-z]+)"',
    ).allMatches(listBody!.group(1)!).map((m) => m.group(1)!).toSet();

    expect(accepted, LogStage.values.map((stage) => stage.name).toSet());
  });

  test('a code-shaped comment is not read as a code', () {
    // Guards the guard: this is the fragility the comment stripping removes.
    const sample = """
// unlike 'INTERNAL_ERROR', which is a server code
/// see 'ANALYSIS_FAILED' for the server-side name
 * "LEGACY_CODE" was retired
  OcrFailure() => 'OCR',
""";

    final codes = RegExp(
      r"=>\s*'([A-Z][A-Z0-9_]*)'",
    ).allMatches(withoutComments(sample)).map((m) => m.group(1)!).toSet();

    expect(codes, {'OCR'});
  });

  test('both crash kinds are covered', () {
    // Named explicitly, because these two are what H1 was about: before
    // F27-T12 an uncaught error had no code at all.
    expect(
      dartCrashCodes(),
      containsAll(const ['UNCAUGHT_FLUTTER_ERROR', 'UNCAUGHT_PLATFORM_ERROR']),
    );
  });
}
