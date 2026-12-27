import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/core/localization/ar_strings.dart';
import 'package:war2aty/core/localization/en_strings.dart';

void main() {
  group('paperAppointmentTime in Arabic', () {
    const spokenByTime = {
      (0, 0): 'الساعة 12 بالليل',
      (4, 59): 'الساعة 4:59 بالليل',
      (5, 0): 'الساعة 5 الصبح',
      (11, 59): 'الساعة 11:59 الصبح',
      (12, 0): 'الساعة 12 الضهر',
      (14, 59): 'الساعة 2:59 الضهر',
      (15, 0): 'الساعة 3 العصر',
      (17, 59): 'الساعة 5:59 العصر',
      (18, 0): 'الساعة 6 بالليل',
      (23, 5): 'الساعة 11:05 بالليل',
    };

    for (final MapEntry(key: (hour, minute), value: spoken)
        in spokenByTime.entries) {
      test('$hour:$minute reads «$spoken»', () {
        expect(const ArStrings().paperAppointmentTime(hour, minute), spoken);
      });
    }
  });

  test('paperAppointmentTime in English keeps AM and PM', () {
    expect(const EnStrings().paperAppointmentTime(15, 0), '3 PM');
  });
}
