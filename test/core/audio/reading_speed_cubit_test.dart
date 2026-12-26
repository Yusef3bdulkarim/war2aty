import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/core/audio/reading_speed.dart';
import 'package:war2aty/core/audio/reading_speed_cubit.dart';
import 'package:war2aty/core/audio/usecases/get_default_reading_speed.dart';
import 'package:war2aty/core/audio/usecases/next_reading_speed.dart';
import 'package:war2aty/core/audio/usecases/set_default_reading_speed.dart';

import '../../support/fakes.dart';

void main() {
  ReadingSpeedCubit buildCubit(FakeDefaultReadingSpeedStore store) {
    final cubit = ReadingSpeedCubit(
      GetDefaultReadingSpeed(store),
      SetDefaultReadingSpeed(store),
      const NextReadingSpeed(),
    );
    addTearDown(cubit.close);
    return cubit;
  }

  test('starts at normal, before anything is loaded', () {
    expect(
      buildCubit(FakeDefaultReadingSpeedStore()).state,
      ReadingSpeed.normal,
    );
  });

  test('load() keeps normal when nothing is persisted', () async {
    final cubit = buildCubit(FakeDefaultReadingSpeedStore());
    await cubit.load();
    expect(cubit.state, ReadingSpeed.normal);
  });

  test('load() restores a persisted speed', () async {
    final cubit = buildCubit(
      FakeDefaultReadingSpeedStore(ReadingSpeed.fastest),
    );
    await cubit.load();
    expect(cubit.state, ReadingSpeed.fastest);
  });

  test('cycle() moves to the next speed and persists it', () async {
    final store = FakeDefaultReadingSpeedStore();
    final cubit = buildCubit(store);
    await cubit.load();

    await cubit.cycle();

    expect(cubit.state, ReadingSpeed.faster);
    expect(await store.readSpeed(), ReadingSpeed.faster);
  });

  test('choose() takes the picked speed and persists it', () async {
    final store = FakeDefaultReadingSpeedStore();
    final cubit = buildCubit(store);

    await cubit.choose(ReadingSpeed.slower);

    expect(cubit.state, ReadingSpeed.slower);
    expect(await store.readSpeed(), ReadingSpeed.slower);
  });

  test('cycling four times returns to normal', () async {
    final cubit = buildCubit(FakeDefaultReadingSpeedStore());
    await cubit.load();

    for (var i = 0; i < 4; i++) {
      await cubit.cycle();
    }

    expect(cubit.state, ReadingSpeed.normal);
  });
}
