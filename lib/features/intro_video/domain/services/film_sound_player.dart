import '../../../../core/error/app_failure.dart';
import '../../../../core/result/result.dart';
import '../entities/film_sound.dart';

abstract interface class FilmSoundPlayer {
  Future<Result<void, AppFailure>> prepare();

  Future<Result<void, AppFailure>> play(FilmSound sound);

  Future<void> dispose();
}
