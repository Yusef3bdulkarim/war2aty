import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/papers/usecases/watch_has_papers.dart';
import '../../../../core/usage/usecases/watch_daily_usage.dart';
import 'home_state.dart';

final class HomeCubit extends Cubit<HomeState> {
  HomeCubit({
    required WatchDailyUsage watchDailyUsage,
    required WatchHasPapers watchHasPapers,
  }) : _watchDailyUsage = watchDailyUsage,
       _watchHasPapers = watchHasPapers,
       super(const HomeState());

  final WatchDailyUsage _watchDailyUsage;
  final WatchHasPapers _watchHasPapers;

  final List<StreamSubscription<void>> _subscriptions = [];

  void start() {
    if (_subscriptions.isNotEmpty) return;

    _subscriptions
      ..add(
        _watchDailyUsage().listen((result) {
          if (isClosed) return;
          emit(
            state.copyWith(
              usage: result.when(
                ok: UsageAvailable.new,
                err: UsageUnavailable.new,
              ),
            ),
          );
        }),
      )
      ..add(
        _watchHasPapers().listen((result) {
          if (isClosed) return;
          emit(
            state.copyWith(
              savedPapers: result.when(
                ok: (hasPapers) => hasPapers
                    ? SavedPapersPresence.some
                    : SavedPapersPresence.none,
                err: (_) => SavedPapersPresence.unknown,
              ),
            ),
          );
        }),
      );
  }

  @override
  Future<void> close() async {
    await Future.wait(_subscriptions.map((s) => s.cancel()));
    return super.close();
  }
}
