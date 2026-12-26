import '../../../../core/localization/app_strings.dart';
import '../../../../core/papers/saved_paper.dart';
import '../../../../core/time/cairo_day.dart';
import '../../domain/usecases/group_papers_by_date.dart';

final class PaperRowView {
  const PaperRowView({
    required this.title,
    required this.savedOn,
    this.daysLeft,
  });

  factory PaperRowView.from(
    SavedPaper paper,
    AppStrings strings, {
    required DateTime now,
  }) {
    final days = daysUntilEvent(paper, now);
    final savedOn = cairoWallClockOf(paper.savedAt);
    return PaperRowView(
      title: paper.explanation.title,
      savedOn: '${savedOn.day}/${savedOn.month}',
      daysLeft: days == null || days < 0 ? null : strings.paperDaysLeft(days),
    );
  }

  final String title;
  final String savedOn;
  final String? daysLeft;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PaperRowView &&
          other.title == title &&
          other.savedOn == savedOn &&
          other.daysLeft == daysLeft;

  @override
  int get hashCode => Object.hash(title, savedOn, daysLeft);
}
