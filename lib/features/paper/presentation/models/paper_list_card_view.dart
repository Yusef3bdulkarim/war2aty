import '../../../../core/localization/app_strings.dart';
import '../../../../core/papers/saved_paper.dart';
import '../../../../core/time/cairo_day.dart';
import '../../domain/services/days_until_event.dart';

final class PaperListCardView {
  const PaperListCardView({
    required this.title,
    this.savedOn,
    this.snippet = '',
    this.daysLeft,
    this.isOnHome = false,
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

  factory PaperListCardView.onHome(
    SavedPaper paper,
    AppStrings strings, {
    required DateTime now,
  }) {
    final days = daysUntilEvent(paper, now);
    return PaperListCardView(
      title: paper.explanation.title,
      daysLeft: days == null || days < 0 ? null : strings.homePaperDue(days),
      isOnHome: true,
    );
  }

  final String title;
  final String? savedOn;
  final String snippet;
  final String? daysLeft;
  final bool isOnHome;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PaperListCardView &&
          other.title == title &&
          other.savedOn == savedOn &&
          other.snippet == snippet &&
          other.daysLeft == daysLeft &&
          other.isOnHome == isOnHome;

  @override
  int get hashCode => Object.hash(title, savedOn, snippet, daysLeft, isOnHome);
}
