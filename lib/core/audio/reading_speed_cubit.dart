import 'package:flutter_bloc/flutter_bloc.dart';

import 'reading_speed.dart';
import 'usecases/get_default_reading_speed.dart';
import 'usecases/next_reading_speed.dart';
import 'usecases/set_default_reading_speed.dart';

final class ReadingSpeedCubit extends Cubit<ReadingSpeed> {
  ReadingSpeedCubit(
    this._getDefaultReadingSpeed,
    this._setDefaultReadingSpeed,
    this._nextReadingSpeed,
  ) : super(ReadingSpeed.normal);

  final GetDefaultReadingSpeed _getDefaultReadingSpeed;
  final SetDefaultReadingSpeed _setDefaultReadingSpeed;
  final NextReadingSpeed _nextReadingSpeed;

  Future<void> load() async {
    final speed = await _getDefaultReadingSpeed();
    if (!isClosed && speed != state) emit(speed);
  }

  Future<void> cycle() => choose(_nextReadingSpeed(state));

  Future<void> choose(ReadingSpeed speed) async {
    if (isClosed) return;
    emit(speed);
    await _setDefaultReadingSpeed(speed);
  }
}
