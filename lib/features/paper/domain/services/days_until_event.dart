import '../../../../core/papers/saved_paper.dart';
import '../../../../core/time/cairo_day.dart';

int? daysUntilEvent(SavedPaper paper, DateTime now) {
  final day = paper.eventDay;
  if (day == null) return null;
  return DateTime.utc(
    day.year,
    day.month,
    day.day,
  ).difference(cairoDateOf(now)).inDays;
}
