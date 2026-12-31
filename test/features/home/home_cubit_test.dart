import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/core/error/app_failure.dart';
import 'package:war2aty/core/papers/usecases/watch_papers.dart';
import 'package:war2aty/core/usage/usecases/watch_daily_usage.dart';
import 'package:war2aty/features/home/presentation/cubit/home_cubit.dart';
import 'package:war2aty/features/home/presentation/cubit/home_state.dart';

import '../../support/fakes.dart';

void main() {
  late FakeUsageRepository usage;
  late FakePapersRepository papers;
  late HomeCubit cubit;
  late DateTime now;

  setUp(() {
    usage = FakeUsageRepository();
    papers = FakePapersRepository();
    now = DateTime.utc(2026, 12, 27, 10);
    cubit = HomeCubit(
      watchDailyUsage: WatchDailyUsage(usage),
      watchPapers: WatchPapers(papers),
      clock: () => now,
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

  test('has nothing loaded before the quota and the papers answer', () {
    expect(cubit.state.hasLoaded, isFalse);
  });

  test('is loaded once the quota and the papers have answered', () async {
    await start();

    expect(cubit.state.hasLoaded, isTrue);
  });

  test('is not whole with the quota alone', () {
    const state = HomeState(usage: UsageAvailable(null));

    expect(state.hasLoaded, isFalse);
  });

  test('is not whole with the papers alone', () {
    const state = HomeState(lastPaper: NoPapersYet());

    expect(state.hasLoaded, isFalse);
  });

  test('a failed read of the quota still loads Home', () async {
    usage.emitFailure();
    await start();

    expect(cubit.state.hasLoaded, isTrue);
  });

  test('a failed read of the papers still loads Home', () async {
    papers.emitFailure();
    await start();

    expect(cubit.state.hasLoaded, isTrue);
    expect(
      cubit.state.lastPaper,
      const LastPaperUnavailable(LocalDatabaseFailure()),
    );
  });

  test('a failed read of the papers keeps the quota warning', () async {
    usage.emit(usageWith(limit: 5, remaining: 2));
    papers.emitFailure();
    await start();

    expect(cubit.state.lastPapersLeft, 2);
  });

  test('says when no paper was ever saved', () async {
    await start();

    expect(cubit.state.lastPaper, const NoPapersYet());
  });

  test('gives the newest saved paper', () async {
    final newest = savedPaperWith(id: 'p2');
    papers.emit([newest, savedPaperWith()]);
    await start();

    expect(cubit.state.lastPaper, LastPaperReady(paper: newest, now: now));
  });

  test('follows the papers as they change', () async {
    papers.emit([savedPaperWith()]);
    await start();

    papers.emit([]);
    await pumpEventQueue();

    expect(cubit.state.lastPaper, const NoPapersYet());
  });

  test('coming back on another day moves the clock of the paper', () async {
    final paper = savedPaperWith();
    papers.emit([paper]);
    await start();

    now = DateTime.utc(2026, 12, 28, 10);
    cubit.shown();

    expect(cubit.state.lastPaper, LastPaperReady(paper: paper, now: now));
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
