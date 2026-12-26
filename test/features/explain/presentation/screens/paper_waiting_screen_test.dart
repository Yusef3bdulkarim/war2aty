import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/core/error/app_failure.dart';
import 'package:war2aty/core/icons/stroke_icon.dart';
import 'package:war2aty/core/localization/app_localizations.dart';
import 'package:war2aty/core/localization/ar_strings.dart';
import 'package:war2aty/core/localization/en_strings.dart';
import 'package:war2aty/core/logging/app_logger.dart';
import 'package:war2aty/core/logging/log_event.dart';
import 'package:war2aty/core/papers/usecases/save_paper.dart';
import 'package:war2aty/core/usage/usecases/sync_daily_usage.dart';
import 'package:war2aty/core/voice/usecases/spoken_guidance.dart';
import 'package:war2aty/features/capture/domain/entities/captured_photo.dart';
import 'package:war2aty/features/capture/domain/usecases/cleanup_capture_files.dart';
import 'package:war2aty/features/capture/domain/usecases/downscale_photo.dart';
import 'package:war2aty/features/explain/domain/services/paper_explain_runner.dart';
import 'package:war2aty/features/explain/domain/usecases/explain_and_save_paper.dart';
import 'package:war2aty/features/explain/domain/usecases/explain_paper.dart';
import 'package:war2aty/features/explain/presentation/cubit/paper_waiting_cubit.dart';
import 'package:war2aty/features/explain/presentation/screens/paper_waiting_screen.dart';

import '../../../../support/fakes.dart';
import '../../../../support/pump_app.dart';
import '../../../../support/ui_audit.dart';
import '../../../../support/voice_fakes.dart';

const _ar = ArStrings();
const _en = EnStrings();

Future<void> _pump(
  WidgetTester tester, {
  Locale locale = AppLocalizations.arabic,
  TextScaler? textScaler,
  bool reducedMotion = false,
  int explainedPapers = 0,
}) async {
  final base = BlocProvider<PaperWaitingCubit>(
    create: (_) => PaperWaitingCubit(
      speakFixedLine: speakerThrough(FakeFixedLinePlayer()),
      spokenGuidance: guidanceAfter(explainedPapers: explainedPapers),
      runner: _endlessRunner(),
      photo: const CapturedPhoto('/tmp/paper.jpg'),
    ),
    child: const PaperWaitingScreen(),
  );
  final screen = reducedMotion
      ? Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: base,
          ),
        )
      : base;
  await pumpApp(
    tester,
    screen,
    locale: locale,
    textScaler: textScaler,
    settle: false,
  );
  await tester.pump();
}

PaperExplainRunner _endlessRunner() => PaperExplainRunner(
  ExplainAndSavePaper(
    DownscalePhoto(FakeImageDownscaler()),
    ExplainPaper(FakeExplainRepository()..gate = Completer<void>()),
    SavePaper(FakePapersRepository(), FakePaperImageStore()),
    SyncDailyUsage(FakeUsageRepository()),
    CleanupCaptureFiles(FakeCaptureFileCleanup()),
    guidanceAfter(explainedPapers: 0),
    readingPreparedThrough(FakeSpeechScriptSource()),
    _SilentLogger(),
  ),
);

final class _SilentLogger implements AppLogger {
  @override
  void failure(AppFailure failure, {LogStage? stage, String? sessionId}) {}

  @override
  void event(LogEvent e) {}
}

final Finder _speakingCapsule = find.byWidgetPredicate(
  (widget) => widget is StrokeIcon && widget.glyph == StrokeGlyph.speaker,
);

bool _anyAnimating(WidgetTester tester) => tester
    .widgetList<AnimatedBuilder>(find.byType(AnimatedBuilder))
    .map((builder) => builder.animation)
    .whereType<AnimationController>()
    .any((controller) => controller.isAnimating);

void main() {
  auditScreenLayout(
    'PaperWaitingScreen',
    (tester, locale, scaler) =>
        _pump(tester, locale: locale, textScaler: scaler),
  );

  group('PaperWaitingScreen', () {
    testWidgets('shows the waiting sentence in Arabic', (tester) async {
      await _pump(tester);

      expect(find.text(_ar.paperWaitingSentence), findsOneWidget);
    });

    testWidgets('shows the waiting sentence in English', (tester) async {
      await _pump(tester, locale: AppLocalizations.english);

      expect(find.text(_en.paperWaitingSentence), findsOneWidget);
    });

    testWidgets('shows the speaking capsule while the line is spoken', (
      tester,
    ) async {
      await _pump(tester);

      expect(_speakingCapsule, findsOneWidget);
    });

    testWidgets('keeps the sentence but no capsule once nothing is spoken', (
      tester,
    ) async {
      await _pump(tester, explainedPapers: SpokenGuidance.papersUntilLearned);

      expect(find.text(_ar.paperWaitingSentence), findsOneWidget);
      expect(_speakingCapsule, findsNothing);
    });

    testWidgets('lays out right-to-left by default', (tester) async {
      await _pump(tester);

      expect(
        Directionality.of(tester.element(find.text(_ar.paperWaitingSentence))),
        TextDirection.rtl,
      );
    });

    testWidgets('survives Large Text without overflowing', (tester) async {
      await _pump(tester, textScaler: const TextScaler.linear(2));

      expect(tester.takeException(), isNull);
    });

    testWidgets('the scan line, the wave bars and the dots are animating', (
      tester,
    ) async {
      await _pump(tester);

      expect(_anyAnimating(tester), isTrue);
    });

    testWidgets('nothing animates under reduced motion', (tester) async {
      await _pump(tester, reducedMotion: true);

      expect(_anyAnimating(tester), isFalse);
      expect(find.byType(AnimatedBuilder), findsWidgets);
    });
  });
}
