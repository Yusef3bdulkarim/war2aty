import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/core/icons/stroke_icon.dart';
import 'package:war2aty/core/theme/app_colors.dart';
import 'package:war2aty/core/widgets/settings_section.dart';

import '../../support/pump_app.dart';

void main() {
  group('SettingsSection', () {
    testWidgets('shows the title and every row', (tester) async {
      await pumpApp(
        tester,
        Scaffold(
          body: SettingsSection(
            title: 'الخصوصية',
            rows: [
              SettingsNavRow(label: 'السماح بإرسال النص للتحليل', onTap: () {}),
            ],
          ),
        ),
      );

      expect(find.text('الخصوصية'), findsOneWidget);
      expect(find.text('السماح بإرسال النص للتحليل'), findsOneWidget);
    });

    testWidgets('without a title, only the card is drawn', (tester) async {
      await pumpApp(
        tester,
        Scaffold(
          body: SettingsSection(
            rows: [SettingsNavRow(label: 'صف', onTap: () {})],
          ),
        ),
      );

      expect(find.byType(Text), findsOneWidget);
    });

    testWidgets('the title reads as a header to assistive tech', (
      tester,
    ) async {
      await pumpApp(
        tester,
        const Scaffold(
          body: SettingsSection(title: 'الخصوصية', rows: []),
        ),
      );

      expect(
        tester.getSemantics(find.text('الخصوصية')),
        isSemantics(isHeader: true),
      );
    });
  });

  group('SettingsValueRow', () {
    testWidgets('shows the label and value, with no description by default', (
      tester,
    ) async {
      await pumpApp(
        tester,
        Scaffold(
          body: SettingsValueRow(
            glyph: StrokeGlyph.globe,
            label: 'اللغة',
            value: 'العربية',
            onTap: () {},
          ),
        ),
      );

      expect(find.text('اللغة'), findsOneWidget);
      expect(find.text('العربية'), findsOneWidget);
    });

    testWidgets('shows a description when given one (F11-T07)', (tester) async {
      await pumpApp(
        tester,
        Scaffold(
          body: SettingsValueRow(
            glyph: StrokeGlyph.speaker,
            label: 'صوت القراءة',
            description: 'الأصوات المتاحة حسب إعدادات الموبايل.',
            value: 'الصوت الافتراضي',
            onTap: () {},
          ),
        ),
      );

      expect(
        find.text('الأصوات المتاحة حسب إعدادات الموبايل.'),
        findsOneWidget,
      );
    });

    testWidgets('tapping the row fires onTap', (tester) async {
      var tapped = false;
      await pumpApp(
        tester,
        Scaffold(
          body: SettingsValueRow(
            glyph: StrokeGlyph.globe,
            label: 'اللغة',
            value: 'العربية',
            onTap: () => tapped = true,
          ),
        ),
      );

      await tester.tap(find.byType(SettingsValueRow));

      expect(tapped, isTrue);
    });
  });

  group('SettingsActionRow (F11-T07)', () {
    testWidgets('shows the label', (tester) async {
      await pumpApp(
        tester,
        Scaffold(
          body: SettingsActionRow(
            glyph: StrokeGlyph.play,
            label: 'تجربة الصوت',
            onTap: () {},
          ),
        ),
      );

      expect(find.text('تجربة الصوت'), findsOneWidget);
    });

    testWidgets('tapping the row fires onTap', (tester) async {
      var tapped = false;
      await pumpApp(
        tester,
        Scaffold(
          body: SettingsActionRow(
            glyph: StrokeGlyph.play,
            label: 'تجربة الصوت',
            onTap: () => tapped = true,
          ),
        ),
      );

      await tester.tap(find.byType(SettingsActionRow));

      expect(tapped, isTrue);
    });

    testWidgets('is brand-colored by default', (tester) async {
      await pumpApp(
        tester,
        Scaffold(
          body: SettingsActionRow(
            glyph: StrokeGlyph.play,
            label: 'تجربة الصوت',
            onTap: () {},
          ),
        ),
      );

      expect(
        tester.widget<StrokeIcon>(find.byType(StrokeIcon)).color,
        AppColors.light.brandPrimary,
      );
      expect(
        tester.widget<Text>(find.text('تجربة الصوت')).style?.color,
        AppColors.light.brandPrimary,
      );
    });

    testWidgets('destructive: true colors it error-red instead (F11-T11)', (
      tester,
    ) async {
      await pumpApp(
        tester,
        Scaffold(
          body: SettingsActionRow(
            glyph: StrokeGlyph.trash,
            label: 'حذف كل المستندات',
            destructive: true,
            onTap: () {},
          ),
        ),
      );

      expect(
        tester.widget<StrokeIcon>(find.byType(StrokeIcon)).color,
        AppColors.light.error,
      );
      expect(
        tester.widget<Text>(find.text('حذف كل المستندات')).style?.color,
        AppColors.light.error,
      );
    });
  });

  group('SettingsNavRow (F11-T12)', () {
    testWidgets('shows the label and a trailing chevron, no leading icon', (
      tester,
    ) async {
      await pumpApp(
        tester,
        Scaffold(
          body: SettingsNavRow(label: 'سياسة الخصوصية', onTap: () {}),
        ),
      );

      expect(find.text('سياسة الخصوصية'), findsOneWidget);
      // The chevron is the row's only icon — no leading glyph like
      // `SettingsValueRow` draws.
      expect(
        tester.widget<StrokeIcon>(find.byType(StrokeIcon)).glyph,
        StrokeGlyph.chevronForward,
      );
    });

    testWidgets('tapping the row fires onTap', (tester) async {
      var tapped = false;
      await pumpApp(
        tester,
        Scaffold(
          body: SettingsNavRow(
            label: 'سياسة الخصوصية',
            onTap: () => tapped = true,
          ),
        ),
      );

      await tester.tap(find.byType(SettingsNavRow));

      expect(tapped, isTrue);
    });
  });
}
