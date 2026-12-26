import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/features/paper/domain/usecases/group_papers_by_date.dart';

import '../../../../support/fakes.dart';

void main() {
  final now = DateTime.utc(2026, 12, 26, 10);
  const group = GroupPapersByDate();

  test('papers with a coming date come first, the nearest on top', () {
    final papers = [
      savedPaperWith(id: 'far', eventDay: DateTime.utc(2027, 1, 7)),
      savedPaperWith(id: 'near', eventDay: DateTime.utc(2026, 12, 29)),
      savedPaperWith(id: 'undated'),
    ];

    final grouped = group(papers, now: now);

    expect(grouped.upcoming.map((p) => p.id), ['near', 'far']);
    expect(grouped.rest.map((p) => p.id), ['undated']);
  });

  test('on the same day the earlier hour comes first, a missing hour last', () {
    final day = DateTime.utc(2026, 12, 29);
    final papers = [
      savedPaperWith(id: 'no-hour', eventDay: day),
      savedPaperWith(id: 'evening', eventDay: day, eventMinuteOfDay: 18 * 60),
      savedPaperWith(id: 'morning', eventDay: day, eventMinuteOfDay: 9 * 60),
    ];

    expect(group(papers, now: now).upcoming.map((p) => p.id), [
      'morning',
      'evening',
      'no-hour',
    ]);
  });

  test('a paper due today stays on top and yesterday drops to the rest', () {
    final papers = [
      savedPaperWith(id: 'yesterday', eventDay: DateTime.utc(2026, 12, 25)),
      savedPaperWith(
        id: 'today',
        eventDay: DateTime.utc(2026, 12, 26),
        eventMinuteOfDay: 0,
      ),
    ];

    final grouped = group(papers, now: now);

    expect(grouped.upcoming.map((p) => p.id), ['today']);
    expect(grouped.rest.map((p) => p.id), ['yesterday']);
  });

  test('today is the day in Cairo, not in UTC', () {
    final paper = savedPaperWith(eventDay: DateTime.utc(2026, 12, 26));

    final justAfterMidnightInCairo = DateTime.utc(2026, 12, 26, 22, 30);

    expect(daysUntilEvent(paper, justAfterMidnightInCairo), -1);
  });

  test('the rest is newest first', () {
    final papers = [
      savedPaperWith(id: 'old', savedAt: DateTime.utc(2026, 10)),
      savedPaperWith(id: 'new', savedAt: DateTime.utc(2026, 12)),
    ];

    expect(group(papers, now: now).rest.map((p) => p.id), ['new', 'old']);
  });
}
