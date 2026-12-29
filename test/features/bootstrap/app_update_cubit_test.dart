import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/core/voice/voice_line.dart';
import 'package:war2aty/features/bootstrap/presentation/cubit/app_update_cubit.dart';
import 'package:war2aty/features/bootstrap/presentation/cubit/app_update_state.dart';
import 'package:war2aty/features/voice/domain/entities/narrator_voice.dart';

import '../../support/app_update.dart';
import '../../support/fakes.dart';

void main() {
  late FakeMinimumAppVersionStore store;
  late FakeFixedLinePlayer player;
  late FakeUsageRepository usage;
  late AppUpdateCubit cubit;

  setUp(() {
    store = FakeMinimumAppVersionStore();
    player = FakeFixedLinePlayer();
    usage = FakeUsageRepository();
    cubit = appUpdateCubit(usage: usage, minimumVersion: store, player: player);
  });
  tearDown(() async {
    await cubit.close();
    await usage.dispose();
  });

  test('says nothing about the version before it has looked', () {
    expect(cubit.state, isA<AppUpdateUnknown>());
  });

  test('an app at the minimum is up to date', () async {
    await store.write('1.1.0');

    await cubit.check();

    expect(cubit.state, isA<AppUpToDate>());
  });

  test('an app below the minimum needs the update', () async {
    await store.write('1.2.0');

    await cubit.check();

    expect(cubit.state, isA<AppUpdateRequired>());
  });

  test('a minimum lowered again opens the app', () async {
    await store.write('1.2.0');
    await cubit.check();

    await store.write('1.0.0');
    await cubit.askServerThenCheck();

    expect(cubit.state, isA<AppUpToDate>());
  });

  test('the update line is said once, in the chosen voice', () async {
    cubit.sayUpdateIsNeeded();
    await pumpEventQueue();

    expect(player.played, [
      VoiceLine.updateRequired.assetPathIn(NarratorVoice.female),
    ]);
  });
}
