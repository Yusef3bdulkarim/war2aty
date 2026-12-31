import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/app_failure.dart';
import '../../../../core/papers/saved_paper.dart';
import '../../../../core/papers/usecases/watch_papers.dart';
import '../../../../core/result/result.dart';
import '../../../../core/usage/usecases/watch_daily_usage.dart';
import 'home_state.dart';

final class HomeCubit extends Cubit<HomeState> {
  HomeCubit({
    required WatchDailyUsage watchDailyUsage,
    required WatchPapers watchPapers,
    DateTime Function()? clock,
  }) : _watchDailyUsage = watchDailyUsage,
       _watchPapers = watchPapers,
       _now = clock ?? DateTime.now,
       super(const HomeState());

  final WatchDailyUsage _watchDailyUsage;
  final WatchPapers _watchPapers;
  final DateTime Function() _now;

  StreamSubscription<void>? _usageSubscription;
  StreamSubscription<void>? _papersSubscription;

  void start() {
    _usageSubscription ??= _watchDailyUsage().listen((result) {
      if (isClosed) return;
      emit(
        state.copyWith(
          usage: result.when(ok: UsageAvailable.new, err: UsageUnavailable.new),
        ),
      );
    });
    _papersSubscription ??= _watchPapers().listen((result) {
      if (isClosed) return;
      emit(state.copyWith(lastPaper: _lastPaperOf(result)));
    });
  }

  void shown() {
    if (state.lastPaper case LastPaperReady(:final paper)) {
      emit(
        state.copyWith(
          lastPaper: LastPaperReady(paper: paper, now: _now()),
        ),
      );
    }
  }

  LastPaperSection _lastPaperOf(Result<List<SavedPaper>, AppFailure> result) =>
      result.when(
        ok: (papers) => papers.isEmpty
            ? const NoPapersYet()
            : LastPaperReady(paper: papers.first, now: _now()),
        err: LastPaperUnavailable.new,
      );

  @override
  Future<void> close() async {
    await Future.wait([
      ?_usageSubscription?.cancel(),
      ?_papersSubscription?.cancel(),
    ]);
    return super.close();
  }
}
