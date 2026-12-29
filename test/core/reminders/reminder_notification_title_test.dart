import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/core/localization/ar_strings.dart';
import 'package:war2aty/core/localization/en_strings.dart';
import 'package:war2aty/core/reminders/reminder.dart';
import 'package:war2aty/core/reminders/reminder_notification_title.dart';
import 'package:war2aty/core/reminders/reminder_status.dart';
import 'package:war2aty/core/time/cairo_day.dart';

void main() {
  const ar = ArStrings();
  const en = EnStrings();
  const note = 'السداد عن طريق فوري';

  /// 15 October 2026 — Egyptian summer time (UTC+3), so a wrong fixed +2
  /// offset anywhere would show up as a shifted day or hour.
  Reminder reminder({int? minuteOfDay = 600, String? description = note}) =>
      Reminder(
        id: 'r1',
        title: 'فاتورة الكهرباء',
        description: description,
        eventDate: DateTime(2026, 10, 15),
        eventMinuteOfDay: minuteOfDay,
        status: ReminderStatus.pending,
        isManual: false,
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      );

  /// A Cairo wall-clock instant, as the scheduler would be handed it.
  DateTime cairo(int day, int hour, [int minute = 0]) =>
      cairoInstant(2026, 10, day, hour, minute);

  String titleAt(DateTime firesAt, {Reminder? of, bool english = false}) =>
      reminderNotificationTitle(
        of ?? reminder(),
        english ? en : ar,
        firesAt: firesAt,
      );

  group('title: how close it is, then the reminder title', () {
    test('three days before', () {
      expect(titleAt(cairo(12, 10)), 'فاضل 3 أيام: عندك تذكير فاتورة الكهرباء');
    });

    test('the day before', () {
      expect(
        titleAt(cairo(14, 10)),
        'بكرة آخر ميعاد: عندك تذكير فاتورة الكهرباء',
      );
    });

    test('two hours before', () {
      expect(titleAt(cairo(15, 8)), 'بعد ساعتين: عندك تذكير فاتورة الكهرباء');
    });

    test('at the event time', () {
      expect(titleAt(cairo(15, 10)), 'دلوقتي: عندك تذكير فاتورة الكهرباء');
    });

    test('two days reads «يومين», not «2 أيام»', () {
      expect(titleAt(cairo(13, 10)), 'فاضل يومين: عندك تذكير فاتورة الكهرباء');
    });

    test('eleven days or more reads «يوم» in the singular', () {
      expect(titleAt(cairo(4, 10)), 'فاضل 11 يوم: عندك تذكير فاتورة الكهرباء');
    });

    test('the day before by the calendar, even under 24 hours', () {
      expect(
        titleAt(cairo(14, 23, 30)),
        'بكرة آخر ميعاد: عندك تذكير فاتورة الكهرباء',
      );
    });

    test('three to ten hours reads «ساعات»', () {
      expect(titleAt(cairo(15, 5)), 'بعد 5 ساعات: عندك تذكير فاتورة الكهرباء');
    });

    test('under an hour: minutes away', () {
      expect(
        titleAt(cairo(15, 9, 40)),
        'بعد 20 دقيقة: عندك تذكير فاتورة الكهرباء',
      );
    });

    test('after the event (a snoozed missed reminder) still reads now', () {
      expect(titleAt(cairo(16, 9)), 'دلوقتي: عندك تذكير فاتورة الكهرباء');
      expect(titleAt(cairo(15, 11)), 'دلوقتي: عندك تذكير فاتورة الكهرباء');
    });

    test('just past midnight Cairo summer time is the event day, not the '
        'day before', () {
      // 00:30 on the 15th Cairo is 21:30 UTC on the 14th; a fixed +2 offset
      // would read it as 23:30 on the 14th and say «بكرة».
      expect(
        titleAt(cairo(15, 0, 30)),
        'بعد 10 ساعات: عندك تذكير فاتورة الكهرباء',
      );
    });

    test('an event with no time, on its day: today', () {
      expect(
        titleAt(cairo(15, 9), of: reminder(minuteOfDay: null)),
        'النهارده: عندك تذكير فاتورة الكهرباء',
      );
    });
  });

  test('never the note, and never the time', () {
    for (final firesAt in [cairo(12, 10), cairo(14, 10), cairo(15, 9, 40)]) {
      expect(titleAt(firesAt), isNot(contains('فوري')));
      expect(titleAt(firesAt), isNot(contains('10:00')));
    }
  });

  group('English mirrors the structure', () {
    const englishNote = 'Payment via Fawry';
    Reminder englishReminder({String? description = englishNote}) => Reminder(
      id: 'r1',
      title: 'Electricity Bill',
      description: description,
      eventDate: DateTime(2026, 10, 15),
      eventMinuteOfDay: 600,
      status: ReminderStatus.pending,
      isManual: false,
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );

    test('titles', () {
      final of = englishReminder();
      expect(
        titleAt(cairo(12, 10), of: of, english: true),
        'In 3 days: You have a reminder for Electricity Bill',
      );
      expect(
        titleAt(cairo(14, 10), of: of, english: true),
        'Due tomorrow: You have a reminder for Electricity Bill',
      );
      expect(
        titleAt(cairo(15, 8), of: of, english: true),
        'In 2 hours: You have a reminder for Electricity Bill',
      );
      expect(
        titleAt(cairo(15, 10), of: of, english: true),
        'Now: You have a reminder for Electricity Bill',
      );
    });
  });
}
