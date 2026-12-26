import '../../../../core/papers/saved_paper.dart';
import '../../../../core/time/cairo_day.dart';
import '../../../../core/utils/list_equality.dart';

final class PapersByDate {
  PapersByDate({
    required List<SavedPaper> upcoming,
    required List<SavedPaper> rest,
  }) : upcoming = List.unmodifiable(upcoming),
       rest = List.unmodifiable(rest);

  final List<SavedPaper> upcoming;
  final List<SavedPaper> rest;

  bool get isEmpty => upcoming.isEmpty && rest.isEmpty;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PapersByDate &&
          listEquals(other.upcoming, upcoming) &&
          listEquals(other.rest, rest);

  @override
  int get hashCode =>
      Object.hash(Object.hashAll(upcoming), Object.hashAll(rest));

  @override
  String toString() =>
      'PapersByDate(${upcoming.length} upcoming, ${rest.length} rest)';
}

int? daysUntilEvent(SavedPaper paper, DateTime now) {
  final day = paper.eventDay;
  if (day == null) return null;
  return DateTime.utc(
    day.year,
    day.month,
    day.day,
  ).difference(cairoDateOf(now)).inDays;
}

final class GroupPapersByDate {
  const GroupPapersByDate();

  static const int _afterEveryStatedMinute = Duration.minutesPerDay;

  PapersByDate call(List<SavedPaper> papers, {required DateTime now}) {
    final upcoming = <SavedPaper>[];
    final rest = <SavedPaper>[];
    for (final paper in papers) {
      final days = daysUntilEvent(paper, now);
      (days != null && days >= 0 ? upcoming : rest).add(paper);
    }

    upcoming.sort((a, b) {
      final byDay = daysUntilEvent(a, now)!.compareTo(daysUntilEvent(b, now)!);
      if (byDay != 0) return byDay;
      final byMinute = _minuteOf(a).compareTo(_minuteOf(b));
      return byMinute != 0 ? byMinute : _newestFirst(a, b);
    });
    rest.sort(_newestFirst);

    return PapersByDate(upcoming: upcoming, rest: rest);
  }

  int _minuteOf(SavedPaper paper) =>
      paper.eventMinuteOfDay ?? _afterEveryStatedMinute;

  int _newestFirst(SavedPaper a, SavedPaper b) =>
      b.savedAt.compareTo(a.savedAt);
}
