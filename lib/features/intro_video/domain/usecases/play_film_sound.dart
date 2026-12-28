import '../../../../core/error/app_failure.dart';
import '../../../../core/result/result.dart';
import '../entities/film_sound.dart';
import '../services/film_sound_player.dart';

final class PlayFilmSound {
  const PlayFilmSound(this._player);

  final FilmSoundPlayer _player;

  Future<Result<void, AppFailure>> prepare() => _player.prepare();

  Future<Result<void, AppFailure>> call(FilmSound sound) => _player.play(sound);

  Future<void> release() => _player.dispose();
}
