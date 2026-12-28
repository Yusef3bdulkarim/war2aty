import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:war2aty/core/error/app_failure.dart';
import 'package:war2aty/features/intro_video/data/services/just_audio_film_sound_player.dart';
import 'package:war2aty/features/intro_video/domain/entities/film_sound.dart';

class _FakeAudioPlayer extends Fake implements AudioPlayer {
  _FakeAudioPlayer({this.failsToLoad = false});

  final bool failsToLoad;
  final List<String> calls = [];
  String? asset;

  @override
  Future<Duration?> setAsset(
    String assetPath, {
    String? package,
    bool preload = true,
    Duration? initialPosition,
    dynamic tag,
  }) async {
    if (failsToLoad) throw PlatformException(code: 'missing');
    asset = assetPath;
    return null;
  }

  @override
  Future<void> pause() async => calls.add('pause');

  @override
  Future<void> seek(Duration? position, {int? index}) async =>
      calls.add('seek ${position?.inMilliseconds}');

  @override
  Future<void> play() async => calls.add('play');

  @override
  Future<void> dispose() async => calls.add('dispose');
}

void main() {
  late List<_FakeAudioPlayer> players;

  setUp(() => players = []);

  JustAudioFilmSoundPlayer soundPlayer({bool failsToLoad = false}) =>
      JustAudioFilmSoundPlayer(
        newPlayer: () {
          final player = _FakeAudioPlayer(failsToLoad: failsToLoad);
          players.add(player);
          return player;
        },
      );

  test('every sound of the film is in the bundle', () {
    for (final sound in FilmSound.values) {
      expect(File(sound.assetPath).existsSync(), isTrue, reason: sound.name);
    }
  });

  test('all the sounds are loaded before the film needs them', () async {
    await soundPlayer().prepare();

    expect(
      [for (final player in players) player.asset],
      [for (final sound in FilmSound.values) sound.assetPath],
    );
  });

  test('a sound starts from its beginning each time', () async {
    final sounds = soundPlayer();
    await sounds.prepare();

    await sounds.play(FilmSound.tap);
    await sounds.play(FilmSound.tap);

    expect(players[FilmSound.tap.index].calls, [
      'pause',
      'seek 0',
      'play',
      'pause',
      'seek 0',
      'play',
    ]);
  });

  test('a sound that cannot be loaded is reported', () async {
    final result = await soundPlayer(failsToLoad: true).prepare();

    expect(result.failureOrNull, isA<AudioPlaybackFailure>());
  });

  test('a sound that was not loaded is reported, not thrown', () async {
    final result = await soundPlayer().play(FilmSound.shutter);

    expect(result.failureOrNull, isA<AudioPlaybackFailure>());
  });

  test('disposing releases every player', () async {
    final sounds = soundPlayer();
    await sounds.prepare();

    await sounds.dispose();

    expect(
      [for (final player in players) player.calls.last],
      ['dispose', 'dispose', 'dispose'],
    );
  });
}
