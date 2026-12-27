import '../../../../core/error/app_failure.dart';
import '../../../../core/usage/daily_usage.dart';

sealed class UsageSection {
  const UsageSection();
}

final class UsageLoading extends UsageSection {
  const UsageLoading();
}

final class UsageAvailable extends UsageSection {
  const UsageAvailable(this.usage);

  final DailyUsage? usage;

  @override
  bool operator ==(Object other) =>
      other is UsageAvailable && other.usage == usage;

  @override
  int get hashCode => Object.hash(UsageAvailable, usage);
}

final class UsageUnavailable extends UsageSection {
  const UsageUnavailable(this.failure);

  final AppFailure failure;

  @override
  bool operator ==(Object other) =>
      other is UsageUnavailable && other.failure == failure;

  @override
  int get hashCode => Object.hash(UsageUnavailable, failure);
}

final class HomeState {
  const HomeState({this.usage = const UsageLoading()});

  static const int _lastPapersOfTheDay = 2;

  final UsageSection usage;

  bool get hasLoaded => usage is! UsageLoading;

  int? get lastPapersLeft => switch (usage) {
    UsageAvailable(usage: DailyUsage(:final remainingCount))
        when remainingCount > 0 && remainingCount <= _lastPapersOfTheDay =>
      remainingCount,
    _ => null,
  };

  @override
  bool operator ==(Object other) => other is HomeState && other.usage == usage;

  @override
  int get hashCode => usage.hashCode;
}
