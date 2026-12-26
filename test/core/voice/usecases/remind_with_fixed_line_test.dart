import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/core/error/app_failure.dart';
import 'package:war2aty/core/voice/usecases/remind_with_fixed_line.dart';
import 'package:war2aty/core/voice/voice_line.dart';
import 'package:war2aty/features/voice/domain/entities/narrator_voice.dart';

import '../../../support/fakes.dart';
import '../../../support/voice_fakes.dart';

void main() {
  const line = VoiceLine.cropContinue;
  late FakeFixedLinePlayer player;
  late RemindWithFixedLine reminder;

  setUp(() {
    player = FakeFixedLinePlayer();
    reminder = RemindWithFixedLine(speakerThrough(player));
  });

  int timesSpoken() => player.played
      .where((p) => p == line.assetPathIn(NarratorVoice.female))
      .length;

  test('speaks the line once on start', () {
    fakeAsync((async) {
      reminder.start(line);
      async.flushMicrotasks();

      expect(timesSpoken(), 1);
    });
  });

  test('repeats after ten quiet seconds, at most twice', () {
    fakeAsync((async) {
      reminder.start(line);
      async.flushMicrotasks();

      async.elapse(const Duration(seconds: 9));
      expect(timesSpoken(), 1);

      async.elapse(const Duration(seconds: 1));
      expect(timesSpoken(), 2);

      async.elapse(const Duration(seconds: 10));
      expect(timesSpoken(), 3);

      async.elapse(const Duration(minutes: 5));
      expect(timesSpoken(), 3);
    });
  });

  test('the quiet gap is counted from the end of the line', () {
    fakeAsync((async) {
      final gate = Completer<void>();
      player.playToEndGate = gate;
      reminder.start(line);
      async.flushMicrotasks();

      async.elapse(const Duration(seconds: 15));
      expect(timesSpoken(), 1);

      player.playToEndGate = null;
      gate.complete();
      async.flushMicrotasks();
      async.elapse(const Duration(seconds: 9));
      expect(timesSpoken(), 1);

      async.elapse(const Duration(seconds: 1));
      expect(timesSpoken(), 2);
    });
  });

  test('a touch restarts the ten-second count', () {
    fakeAsync((async) {
      reminder.start(line);
      async.flushMicrotasks();

      async.elapse(const Duration(seconds: 8));
      reminder.userActed();
      async.elapse(const Duration(seconds: 8));
      expect(timesSpoken(), 1);

      async.elapse(const Duration(seconds: 2));
      expect(timesSpoken(), 2);
    });
  });

  test('a line started without repeat is spoken once', () {
    fakeAsync((async) {
      reminder.start(line, repeat: false);
      async.flushMicrotasks();

      async.elapse(const Duration(minutes: 1));
      expect(timesSpoken(), 1);
    });
  });

  test('stop cancels a pending repeat and stops the line', () {
    fakeAsync((async) {
      reminder.start(line);
      async.flushMicrotasks();

      unawaited(reminder.stop());
      async.flushMicrotasks();
      async.elapse(const Duration(minutes: 1));

      expect(timesSpoken(), 1);
      expect(player.stopCount, 1);
    });
  });

  test('stopping while the line plays schedules no repeat', () {
    fakeAsync((async) {
      player.playToEndGate = Completer<void>();
      reminder.start(line);
      async.flushMicrotasks();

      unawaited(reminder.stop());
      async.flushMicrotasks();
      async.elapse(const Duration(minutes: 1));

      expect(timesSpoken(), 1);
    });
  });

  test('a touch after stop starts nothing', () {
    fakeAsync((async) {
      reminder.start(line);
      async.flushMicrotasks();
      unawaited(reminder.stop());
      async.flushMicrotasks();

      reminder.userActed();
      async.elapse(const Duration(minutes: 1));

      expect(timesSpoken(), 1);
    });
  });

  test('a hidden app is not spoken to', () {
    fakeAsync((async) {
      reminder.start(line);
      async.flushMicrotasks();

      async.elapse(const Duration(seconds: 5));
      reminder.appHidden();
      async.elapse(const Duration(minutes: 1));

      expect(timesSpoken(), 1);
    });
  });

  test('coming back restarts the count without speaking at once', () {
    fakeAsync((async) {
      reminder.start(line);
      async.flushMicrotasks();
      reminder.appHidden();
      async.elapse(const Duration(minutes: 1));

      reminder.appShown();
      async.flushMicrotasks();
      expect(timesSpoken(), 1);

      async.elapse(const Duration(seconds: 10));
      expect(timesSpoken(), 2);
    });
  });

  test(
    'hiding the app while the line plays defers the count to its return',
    () {
      fakeAsync((async) {
        final gate = Completer<void>();
        player.playToEndGate = gate;
        reminder.start(line);
        async.flushMicrotasks();

        reminder.appHidden();
        player.playToEndGate = null;
        gate.complete();
        async.flushMicrotasks();
        async.elapse(const Duration(minutes: 1));
        expect(timesSpoken(), 1);

        reminder.appShown();
        async.elapse(const Duration(seconds: 10));
        expect(timesSpoken(), 2);
      });
    },
  );

  test('showing the app after the repeats are spent starts nothing', () {
    fakeAsync((async) {
      reminder.start(line);
      async.flushMicrotasks();
      async.elapse(const Duration(seconds: 20));
      expect(timesSpoken(), 3);

      reminder.appHidden();
      reminder.appShown();
      async.elapse(const Duration(minutes: 1));

      expect(timesSpoken(), 3);
    });
  });

  test('a line that fails to play is not repeated', () {
    fakeAsync((async) {
      player.failure = const AudioPlaybackFailure();
      reminder.start(line);
      async.flushMicrotasks();

      player.failure = null;
      async.elapse(const Duration(minutes: 1));

      expect(player.played, isEmpty);
    });
  });
}
