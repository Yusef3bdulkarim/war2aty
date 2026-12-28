import 'dart:async';

import 'package:just_audio/just_audio.dart';

import '../../../../core/error/app_failure.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/film_sound.dart';
import '../../domain/services/film_sound_player.dart';

final class JustAudioFilmSoundPlayer implements FilmSoundPlayer {
  JustAudioFilmSoundPlayer({AudioPlayer Function()? newPlayer})
    : _newPlayer = newPlayer ?? AudioPlayer.new;

  final AudioPlayer Function() _newPlayer;
  final Map<FilmSound, AudioPlayer> _players = {};
  bool _isDisposed = false;

  @override
  Future<Result<void, AppFailure>> prepare() async {
    try {
      for (final sound in FilmSound.values) {
        if (_isDisposed) break;
        final player = _players[sound] = _newPlayer();
        await player.setAsset(sound.assetPath);
      }
      return const Ok(null);
    } on Object {
      return const Err(AudioPlaybackFailure());
    }
  }

  @override
  Future<Result<void, AppFailure>> play(FilmSound sound) async {
    final player = _players[sound];
    if (player == null || _isDisposed) return const Err(AudioPlaybackFailure());
    try {
      await player.pause();
      await player.seek(Duration.zero);
      unawaited(player.play().onError((_, _) {}));
      return const Ok(null);
    } on Object {
      return const Err(AudioPlaybackFailure());
    }
  }

  @override
  Future<void> dispose() async {
    _isDisposed = true;
    final players = [..._players.values];
    _players.clear();
    for (final player in players) {
      await player.dispose();
    }
  }
}
