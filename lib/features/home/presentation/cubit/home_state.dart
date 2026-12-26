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

enum SavedPapersPresence { loading, none, some, unknown }

final class HomeState {
  const HomeState({
    this.usage = const UsageLoading(),
    this.savedPapers = SavedPapersPresence.loading,
  });

  static const int _lastPapersOfTheDay = 2;

  final UsageSection usage;
  final SavedPapersPresence savedPapers;

  bool get hasLoaded =>
      usage is! UsageLoading && savedPapers != SavedPapersPresence.loading;

  bool get invitesFirstPaper => savedPapers == SavedPapersPresence.none;

  int? get lastPapersLeft => switch (usage) {
    UsageAvailable(usage: DailyUsage(:final remainingCount))
        when remainingCount > 0 && remainingCount <= _lastPapersOfTheDay =>
      remainingCount,
    _ => null,
  };

  HomeState copyWith({UsageSection? usage, SavedPapersPresence? savedPapers}) =>
      HomeState(
        usage: usage ?? this.usage,
        savedPapers: savedPapers ?? this.savedPapers,
      );

  @override
  bool operator ==(Object other) =>
      other is HomeState &&
      other.usage == usage &&
      other.savedPapers == savedPapers;

  @override
  int get hashCode => Object.hash(usage, savedPapers);
}
