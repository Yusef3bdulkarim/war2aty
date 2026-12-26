import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/core/papers/usecases/watch_has_papers.dart';
import 'package:war2aty/core/usage/usecases/watch_daily_usage.dart';
import 'package:war2aty/features/home/presentation/cubit/home_cubit.dart';

import '../../support/fakes.dart';

void main() {
  late FakeUsageRepository usage;
  late FakePapersRepository papers;
  late HomeCubit cubit;

  setUp(() {
    usage = FakeUsageRepository();
    papers = FakePapersRepository();
    cubit = HomeCubit(
      watchDailyUsage: WatchDailyUsage(usage),
      watchHasPapers: WatchHasPapers(papers),
    );
  });
  tearDown(() async {
    await cubit.close();
    await usage.dispose();
    await papers.dispose();
  });

  Future<void> start() async {
    cubit.start();
    await pumpEventQueue();
  }

  test('has nothing loaded before the database answers', () {
    expect(cubit.state.hasLoaded, isFalse);
  });

  test('is loaded once both the quota and the papers have answered', () async {
    await start();

    expect(cubit.state.hasLoaded, isTrue);
  });

  test('invites the first paper until one is saved', () async {
    await start();
    expect(cubit.state.invitesFirstPaper, isTrue);

    papers.emit([savedPaperWith()]);
    await pumpEventQueue();

    expect(cubit.state.invitesFirstPaper, isFalse);
  });

  test(
    'a failed read of the papers still loads Home, inviting nothing',
    () async {
      papers.emitFailure();
      await start();

      expect(cubit.state.hasLoaded, isTrue);
      expect(cubit.state.invitesFirstPaper, isFalse);
    },
  );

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
