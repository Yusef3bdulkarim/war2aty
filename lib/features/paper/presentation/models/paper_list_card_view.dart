import '../../../../core/localization/app_strings.dart';
import '../../../../core/papers/saved_paper.dart';
import '../../../../core/time/cairo_day.dart';
import '../../domain/services/days_until_event.dart';

final class PaperListCardView {
  const PaperListCardView({
    required this.title,
    required this.savedOn,
    required this.snippet,
    this.daysLeft,
  });

  factory PaperListCardView.from(
    SavedPaper paper,
    AppStrings strings, {
    required DateTime now,
  }) {
    final days = daysUntilEvent(paper, now);
    final savedOn = cairoWallClockOf(paper.savedAt);
    return PaperListCardView(
      title: paper.explanation.title,
      savedOn: '${savedOn.day}/${savedOn.month}',
      snippet: paper.explanation.paragraphs.join(' '),
      daysLeft: days == null || days < 0 ? null : strings.paperDaysLeft(days),
    );
  }

  final String title;
  final String savedOn;
  final String snippet;
  final String? daysLeft;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PaperListCardView &&
          other.title == title &&
          other.savedOn == savedOn &&
          other.snippet == snippet &&
          other.daysLeft == daysLeft;

  @override
  int get hashCode => Object.hash(title, savedOn, snippet, daysLeft);
}
