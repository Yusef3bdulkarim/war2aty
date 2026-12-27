import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/core/localization/ar_strings.dart';
import 'package:war2aty/core/papers/paper_explanation.dart';
import 'package:war2aty/core/papers/paper_status.dart';
import 'package:war2aty/core/papers/paper_todo.dart';
import 'package:war2aty/features/paper/presentation/models/paper_list_card_view.dart';

import '../../../../support/fakes.dart';

void main() {
  const strings = ArStrings();
  final now = DateTime.utc(2026, 12, 26, 10);

  const wordsByDays = {
    0: 'النهارده',
    1: 'بكرة',
    2: 'يومين',
    3: '3 أيام',
    10: '10 أيام',
    12: '12 يوم',
    105: '105 أيام',
  };
  for (final MapEntry(key: days, value: words) in wordsByDays.entries) {
    test('a paper due in $days days says «$words»', () {
      final view = PaperListCardView.from(
        savedPaperWith(eventDay: DateTime.utc(2026, 12, 26 + days)),
        strings,
        now: now,
      );

      expect(view.daysLeft, words);
    });
  }

  const wordsOnHomeByDays = {
    0: 'النهارده',
    1: 'بكرة',
    2: 'بعد يومين',
    3: 'بعد 3 أيام',
    24: 'بعد 24 يوم',
  };
  for (final MapEntry(key: days, value: words) in wordsOnHomeByDays.entries) {
    test('on Home a paper due in $days days says «$words»', () {
      final view = PaperListCardView.onHome(
        savedPaperWith(eventDay: DateTime.utc(2026, 12, 26 + days)),
        strings,
        now: now,
      );

      expect(view.daysLeft, words);
    });
  }

  test('on Home a past date shows no days left', () {
    final view = PaperListCardView.onHome(
      savedPaperWith(eventDay: DateTime.utc(2026, 12, 20)),
      strings,
      now: now,
    );

    expect(view.daysLeft, isNull);
  });

  test('on Home the card carries neither the snippet nor the saved day', () {
    final view = PaperListCardView.onHome(savedPaperWith(), strings, now: now);

    expect((view.snippet, view.savedOn), ('', null));
  });

  test('a past date shows no days left, only when the paper was saved', () {
    final view = PaperListCardView.from(
      savedPaperWith(
        eventDay: DateTime.utc(2026, 12, 20),
        savedAt: DateTime.utc(2026, 10, 28, 9),
      ),
      strings,
      now: now,
    );

    expect(view.daysLeft, isNull);
    expect(view.savedOn, '28/10');
  });

  test('the snippet runs the paragraphs of the explanation together', () {
    final view = PaperListCardView.from(
      savedPaperWith(
        explanation: PaperExplanation(
          title: 'خطاب من البنك',
          status: PaperStatus.success,
          paragraphs: const ['البنك بيطلب منك تروح الفرع.', 'خد البطاقة معاك.'],
          todo: const PaperTodo(required: true, text: 'روح الفرع'),
        ),
      ),
      strings,
      now: now,
    );

    expect(view.snippet, 'البنك بيطلب منك تروح الفرع. خد البطاقة معاك.');
  });
}
