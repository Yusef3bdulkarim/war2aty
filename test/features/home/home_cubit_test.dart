import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/core/usage/usecases/watch_daily_usage.dart';
import 'package:war2aty/features/home/presentation/cubit/home_cubit.dart';

import '../../support/fakes.dart';

void main() {
  late FakeUsageRepository usage;
  late HomeCubit cubit;

  setUp(() {
    usage = FakeUsageRepository();
    cubit = HomeCubit(watchDailyUsage: WatchDailyUsage(usage));
  });
  tearDown(() async {
    await cubit.close();
    await usage.dispose();
  });

  Future<void> start() async {
    cubit.start();
    await pumpEventQueue();
  }

  test('has nothing loaded before the quota answers', () {
    expect(cubit.state.hasLoaded, isFalse);
  });

  test('is loaded once the quota has answered', () async {
    await start();

    expect(cubit.state.hasLoaded, isTrue);
  });

  test('a failed read of the quota still loads Home', () async {
    usage.emitFailure();
    await start();

    expect(cubit.state.hasLoaded, isTrue);
  });

  const warningByRemaining = {5: null, 3: null, 2: 2, 1: 1, 0: null};
  for (final MapEntry(key: remaining, value: warning)
      in warningByRemaining.entries) {
    test('with $remaining papers left it warns about $warning', () async {
      usage.emit(usageWith(limit: 5, remaining: remaining));
      await start();

      expect(cubit.state.lastPapersLeft, warning);
    });
  }
}
