import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/features/paper/domain/services/days_until_event.dart';

import '../../../../support/fakes.dart';

void main() {
  final now = DateTime.utc(2026, 12, 26, 10);

  test('a paper without a date has no days left', () {
    expect(daysUntilEvent(savedPaperWith(), now), isNull);
  });

  test('a paper due today has zero days left', () {
    final paper = savedPaperWith(eventDay: DateTime.utc(2026, 12, 26));

    expect(daysUntilEvent(paper, now), 0);
  });

  test('today is the day in Cairo, not in UTC', () {
    final paper = savedPaperWith(eventDay: DateTime.utc(2026, 12, 26));

    final justAfterMidnightInCairo = DateTime.utc(2026, 12, 26, 22, 30);

    expect(daysUntilEvent(paper, justAfterMidnightInCairo), -1);
  });
}
