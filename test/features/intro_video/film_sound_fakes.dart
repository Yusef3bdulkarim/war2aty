import 'package:war2aty/core/error/app_failure.dart';
import 'package:war2aty/core/result/result.dart';
import 'package:war2aty/features/intro_video/domain/entities/film_sound.dart';
import 'package:war2aty/features/intro_video/domain/services/film_sound_player.dart';

final class FakeFilmSoundPlayer implements FilmSoundPlayer {
  final List<FilmSound> played = [];
  int prepareCount = 0;
  int disposeCount = 0;

  @override
  Future<Result<void, AppFailure>> prepare() async {
    prepareCount++;
    return const Ok(null);
  }

  @override
  Future<Result<void, AppFailure>> play(FilmSound sound) async {
    played.add(sound);
    return const Ok(null);
  }

  @override
  Future<void> dispose() async => disposeCount++;
}
