import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/core/error/app_failure.dart';
import 'package:war2aty/core/result/result.dart';
import 'package:war2aty/core/voice/fixed_line_player.dart';
import 'package:war2aty/core/voice/usecases/get_narrator_voice.dart';
import 'package:war2aty/core/voice/usecases/speak_fixed_line.dart';
import 'package:war2aty/core/voice/voice_line.dart';
import 'package:war2aty/features/voice/domain/entities/narrator_voice.dart';

import '../../../support/voice_fakes.dart';

/// F37-T20 · `SpeakFixedLine`.
///
/// Small on purpose: the use case's whole job is to turn a [VoiceLine] into the
/// right asset path and hand it to the player. What is worth pinning is that it
/// reaches **no engine** — the point of the bundled lines — and that a player
/// failure comes back as a failure instead of escaping as an exception onto a
/// screen that only wanted to speak.
void main() {
  late _FakeFixedLinePlayer player;
  late FakeNarratorVoiceStore voiceStore;
  late SpeakFixedLine speak;

  setUp(() {
    player = _FakeFixedLinePlayer();
    voiceStore = FakeNarratorVoiceStore();
    speak = SpeakFixedLine(player, GetNarratorVoice(voiceStore));
  });

  test('plays the asset path of the line it is given', () async {
    final result = await speak(VoiceLine.failOffline);

    expect(result.isOk, isTrue);
    expect(player.played, ['assets/voice_lines/female/fail_offline.m4a']);
  });

  test(
    'every line resolves to a path the player is actually asked for',
    () async {
      // One id wrong here is one screen that says nothing, so the mapping is
      // asserted for all of them rather than for a sample.
      for (final line in VoiceLine.values) {
        await speak(line);
      }

      expect(
        player.played,
        VoiceLine.values
            .map((line) => line.assetPathIn(NarratorVoice.female))
            .toList(),
      );
    },
  );

  test('follows the chosen voice from one line to the next', () async {
    await speak(VoiceLine.failOffline);
    voiceStore.voice = NarratorVoice.male;
    await speak(VoiceLine.failOffline);

    expect(player.played, [
      'assets/voice_lines/female/fail_offline.m4a',
      'assets/voice_lines/male/fail_offline.m4a',
    ]);
  });

  test('a preview plays the asked voice, not the chosen one', () async {
    await speak.playToEnd(VoiceLine.voicePreview, voice: NarratorVoice.male);

    expect(player.played, ['assets/voice_lines/male/voice_preview.m4a']);
  });

  test('a line stopped before its voice is known is never played', () async {
    final speaking = speak(VoiceLine.cropContinue);
    await speak.stop();
    await speaking;

    expect(player.played, isEmpty);
  });

  test('returns the player failure rather than throwing', () async {
    player.failure = const AudioPlaybackFailure();

    final result = await speak(VoiceLine.noArabicVoice);

    expect(result.isErr, isTrue);
    expect(result.failureOrNull, isA<AudioPlaybackFailure>());
  });

  test('stop reaches the player', () async {
    await speak(VoiceLine.waitingReading);
    await speak.stop();

    expect(player.stops, 1);
  });

  test('stop is forwarded even with nothing playing', () async {
    // The screen does not track whether its line has finished; it just stops on
    // the way out. A use case that guessed would guess wrong.
    await speak.stop();

    expect(player.stops, 1);
  });

  test('starts and stops its lines as the same owner', () async {
    await speak(VoiceLine.cropContinue);
    await speak.playToEnd(VoiceLine.waitingReading);
    await speak.stop();

    expect(player.owners, [same(speak), same(speak)]);
    expect(player.stopOwners, [same(speak)]);
  });

  test('two instances on one player are different owners', () async {
    final otherScreen = speakerThrough(player);

    await speak(VoiceLine.cropContinue);
    await otherScreen(VoiceLine.waitingReading);

    expect(identical(player.owners[0], player.owners[1]), isFalse);
  });

  test('playToEnd plays the asset path of the line it is given', () async {
    final result = await speak.playToEnd(VoiceLine.waitingReading);

    expect(result.isOk, isTrue);
    expect(player.played, ['assets/voice_lines/female/waiting_reading.m4a']);
  });

  test('playToEnd returns the player failure rather than throwing', () async {
    player.failure = const AudioPlaybackFailure();

    final result = await speak.playToEnd(VoiceLine.noArabicVoice);

    expect(result.isErr, isTrue);
    expect(result.failureOrNull, isA<AudioPlaybackFailure>());
  });

  test('pause and resume reach the player as the owner of the line', () async {
    await speak.playToEnd(VoiceLine.videoPaper);

    await speak.pause();
    await speak.resume();

    expect(player.pauseOwners, player.owners);
    expect(player.resumeOwners, player.owners);
  });
}

final class _FakeFixedLinePlayer implements FixedLinePlayer {
  final List<String> played = [];
  int stops = 0;
  int disposals = 0;
  AppFailure? failure;

  final List<Object> owners = [];
  final List<Object> stopOwners = [];

  @override
  Future<Result<void, AppFailure>> play(
    String assetPath, {
    required Object owner,
  }) async {
    owners.add(owner);
    if (failure != null) return Err(failure!);
    played.add(assetPath);
    return const Ok(null);
  }

  @override
  Future<Result<void, AppFailure>> playToEnd(
    String assetPath, {
    required Object owner,
  }) async {
    owners.add(owner);
    if (failure != null) return Err(failure!);
    played.add(assetPath);
    return const Ok(null);
  }

  final List<Object> pauseOwners = [];
  final List<Object> resumeOwners = [];

  @override
  Future<void> pause({required Object owner}) async => pauseOwners.add(owner);

  @override
  Future<void> resume({required Object owner}) async => resumeOwners.add(owner);

  @override
  Future<void> stop({required Object owner}) async {
    stops++;
    stopOwners.add(owner);
  }

  @override
  Future<void> dispose() async => disposals++;
}
