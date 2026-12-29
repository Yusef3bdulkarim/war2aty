import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/core/error/app_failure.dart';
import 'package:war2aty/core/voice/usecases/remind_with_fixed_line.dart';
import 'package:war2aty/core/voice/voice_line.dart';
import 'package:war2aty/features/explain/domain/entities/paper_failure_kind.dart';
import 'package:war2aty/features/explain/presentation/cubit/paper_failure_cubit.dart';
import 'package:war2aty/features/voice/domain/entities/narrator_voice.dart';

import '../../../../support/fakes.dart';
import '../../../../support/voice_fakes.dart';

void main() {
  late FakeFixedLinePlayer player;

  setUp(() {
    player = FakeFixedLinePlayer();
  });

  PaperFailureCubit buildCubit(PaperFailureKind kind) => PaperFailureCubit(
    reminder: RemindWithFixedLine(speakerThrough(player)),
    kind: kind,
  );

  test('speaks fail_offline for the offline kind on open', () async {
    final cubit = buildCubit(PaperFailureKind.offline);
    await pumpEventQueue();

    expect(player.played, [
      VoiceLine.failOffline.assetPathIn(NarratorVoice.female),
    ]);

    await cubit.close();
  });

  test('speaks fail_limit for the limitReached kind on open', () async {
    final cubit = buildCubit(PaperFailureKind.limitReached);
    await pumpEventQueue();

    expect(player.played, [
      VoiceLine.failLimit.assetPathIn(NarratorVoice.female),
    ]);

    await cubit.close();
  });

  test('speaks fail_service for the serviceProblem kind on open', () async {
    final cubit = buildCubit(PaperFailureKind.serviceProblem);
    await pumpEventQueue();

    expect(player.played, [
      VoiceLine.failService.assetPathIn(NarratorVoice.female),
    ]);

    await cubit.close();
  });

  test('stops the line on close', () async {
    final cubit = buildCubit(PaperFailureKind.offline);
    await pumpEventQueue();

    await cubit.close();

    expect(player.stopCount, 1);
  });

  test('close stops even when the line failed to start', () async {
    player.failure = const AudioPlaybackFailure();
    final cubit = buildCubit(PaperFailureKind.serviceProblem);
    await pumpEventQueue();

    expect(player.played, isEmpty);

    await cubit.close();

    expect(player.stopCount, 1);
  });

  group('repeats while the screen waits (T52e)', () {
    test(
      'fail_offline is said again after ten quiet seconds, twice at most',
      () {
        fakeAsync((async) {
          final cubit = buildCubit(PaperFailureKind.offline);
          async.flushMicrotasks();

          async.elapse(const Duration(seconds: 10));
          expect(player.played, hasLength(2));

          async.elapse(const Duration(minutes: 1));
          expect(player.played, [
            for (var i = 0; i < 3; i++)
              VoiceLine.failOffline.assetPathIn(NarratorVoice.female),
          ]);

          unawaited(cubit.close());
          async.flushMicrotasks();
        });
      },
    );

    test('fail_service is repeated too', () {
      fakeAsync((async) {
        final cubit = buildCubit(PaperFailureKind.serviceProblem);
        async.flushMicrotasks();

        async.elapse(const Duration(seconds: 10));
        expect(player.played, hasLength(2));

        unawaited(cubit.close());
        async.flushMicrotasks();
      });
    });

    test('fail_service_day is said once: nothing can be done today', () {
      fakeAsync((async) {
        final cubit = buildCubit(PaperFailureKind.serviceUsedUp);
        async.flushMicrotasks();

        async.elapse(const Duration(minutes: 1));
        expect(player.played, [
          VoiceLine.failServiceDay.assetPathIn(NarratorVoice.female),
        ]);

        unawaited(cubit.close());
        async.flushMicrotasks();
      });
    });

    test('fail_limit is said once: there is nothing to do on this screen', () {
      fakeAsync((async) {
        final cubit = buildCubit(PaperFailureKind.limitReached);
        async.flushMicrotasks();

        async.elapse(const Duration(minutes: 1));
        expect(player.played, [
          VoiceLine.failLimit.assetPathIn(NarratorVoice.female),
        ]);

        unawaited(cubit.close());
        async.flushMicrotasks();
      });
    });

    test('a touch restarts the ten-second wait', () {
      fakeAsync((async) {
        final cubit = buildCubit(PaperFailureKind.offline);
        async.flushMicrotasks();

        async.elapse(const Duration(seconds: 8));
        cubit.userActed();
        async.elapse(const Duration(seconds: 8));
        expect(player.played, hasLength(1));

        async.elapse(const Duration(seconds: 2));
        expect(player.played, hasLength(2));

        unawaited(cubit.close());
        async.flushMicrotasks();
      });
    });

    test('nothing is said while the app is in the background', () {
      fakeAsync((async) {
        final cubit = buildCubit(PaperFailureKind.offline);
        async.flushMicrotasks();

        cubit.appHidden();
        async.elapse(const Duration(minutes: 1));
        expect(player.played, hasLength(1));

        cubit.appShown();
        async.elapse(const Duration(seconds: 10));
        expect(player.played, hasLength(2));

        unawaited(cubit.close());
        async.flushMicrotasks();
      });
    });

    test('closing the screen ends the repeats', () {
      fakeAsync((async) {
        final cubit = buildCubit(PaperFailureKind.offline);
        async.flushMicrotasks();

        unawaited(cubit.close());
        async.flushMicrotasks();
        async.elapse(const Duration(minutes: 1));

        expect(player.played, hasLength(1));
      });
    });
  });
}
