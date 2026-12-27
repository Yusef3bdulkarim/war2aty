import '../../../../core/error/app_failure.dart';
import '../../../../core/papers/saved_paper.dart';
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

sealed class LastPaperSection {
  const LastPaperSection();
}

final class LastPaperLoading extends LastPaperSection {
  const LastPaperLoading();
}

final class NoPapersYet extends LastPaperSection {
  const NoPapersYet();
}

final class LastPaperReady extends LastPaperSection {
  const LastPaperReady({required this.paper, required this.now});

  final SavedPaper paper;
  final DateTime now;

  @override
  bool operator ==(Object other) =>
      other is LastPaperReady && other.paper == paper && other.now == now;

  @override
  int get hashCode => Object.hash(LastPaperReady, paper, now);
}

final class LastPaperUnavailable extends LastPaperSection {
  const LastPaperUnavailable(this.failure);

  final AppFailure failure;

  @override
  bool operator ==(Object other) =>
      other is LastPaperUnavailable && other.failure == failure;

  @override
  int get hashCode => Object.hash(LastPaperUnavailable, failure);
}

final class HomeState {
  const HomeState({
    this.usage = const UsageLoading(),
    this.lastPaper = const LastPaperLoading(),
  });

  static const int _lastPapersOfTheDay = 2;

  final UsageSection usage;
  final LastPaperSection lastPaper;

  bool get hasLoaded =>
      usage is! UsageLoading && lastPaper is! LastPaperLoading;

  int? get lastPapersLeft => switch (usage) {
    UsageAvailable(usage: DailyUsage(:final remainingCount))
        when remainingCount > 0 && remainingCount <= _lastPapersOfTheDay =>
      remainingCount,
    _ => null,
  };

  HomeState copyWith({UsageSection? usage, LastPaperSection? lastPaper}) =>
      HomeState(
        usage: usage ?? this.usage,
        lastPaper: lastPaper ?? this.lastPaper,
      );

  @override
  bool operator ==(Object other) =>
      other is HomeState &&
      other.usage == usage &&
      other.lastPaper == lastPaper;

  @override
  int get hashCode => Object.hash(usage, lastPaper);
}
