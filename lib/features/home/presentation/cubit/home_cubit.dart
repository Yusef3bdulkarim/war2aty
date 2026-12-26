import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/usage/usecases/watch_daily_usage.dart';
import 'home_state.dart';

final class HomeCubit extends Cubit<HomeState> {
  HomeCubit({required WatchDailyUsage watchDailyUsage})
    : _watchDailyUsage = watchDailyUsage,
      super(const HomeState());

  final WatchDailyUsage _watchDailyUsage;

  StreamSubscription<void>? _usageSubscription;

  void start() {
    _usageSubscription ??= _watchDailyUsage().listen((result) {
      if (isClosed) return;
      emit(
        HomeState(
          usage: result.when(ok: UsageAvailable.new, err: UsageUnavailable.new),
        ),
      );
    });
  }

  @override
  Future<void> close() async {
    await _usageSubscription?.cancel();
    return super.close();
  }
}
