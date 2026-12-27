import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/core/papers/build_paper_voice_segments.dart';
import 'package:war2aty/core/papers/paper_caution.dart';
import 'package:war2aty/core/papers/paper_contact.dart';
import 'package:war2aty/core/papers/paper_date.dart';
import 'package:war2aty/core/papers/paper_explanation.dart';
import 'package:war2aty/core/papers/paper_place.dart';
import 'package:war2aty/core/papers/paper_status.dart';
import 'package:war2aty/core/papers/paper_todo.dart';

PaperExplanation buildFull() => PaperExplanation(
  title: 'فاتورة الكهربا',
  status: PaperStatus.success,
  paragraphs: const [
    'دي فاتورة كهربا من الشركة.',
    'المفروض تدفعها قبل الميعاد.',
  ],
  todo: const PaperTodo(required: true, text: 'ادفع قبل الميعاد.'),
  date: PaperDate(day: DateTime(2026, 11, 25), text: 'آخر ميعاد للدفع'),
  caution: const PaperCaution(text: 'بيتضاف رسم تأخير.'),
  contact: const PaperContact(name: 'شركة الكهرباء', phone: '121'),
  place: const PaperPlace(text: 'شارع الجمهورية'),
);

PaperExplanation buildMinimal() => PaperExplanation(
  title: 'جواب من البنك',
  status: PaperStatus.success,
  paragraphs: const ['دي ورقة من البنك.'],
  todo: const PaperTodo(required: false, text: 'مش مطلوب منك حاجة.'),
);

void main() {
  const build = BuildPaperVoiceSegments();

  group('BuildPaperVoiceSegments', () {
    test('a full paper yields one segment per card, in card order', () {
      final segments = build(buildFull());

      expect(segments.map((s) => s.id).toList(), [
        'explain',
        'todo',
        'date',
        'caution',
        'contact',
        'place',
      ]);
    });

    test(
      'the explain segment says it will explain, then opens with the title',
      () {
        final segments = build(buildFull());

        expect(
          segments.first.text,
          'هشرحلك الورقة. فاتورة الكهربا. دي فاتورة كهربا من الشركة. '
          'المفروض تدفعها قبل الميعاد.',
        );
      },
    );

    test('the todo segment asks what to do, then answers', () {
      final segments = build(buildFull());

      expect(segments[1].text, 'المفروض تعمل إيه؟ ادفع قبل الميعاد.');
    });

    test('the date segment speaks date.text, never a formatted date', () {
      final segments = build(buildFull());

      final dateSegment = segments.firstWhere((s) => s.id == 'date');
      expect(dateSegment.text, 'عندك ميعاد. آخر ميعاد للدفع');
      expect(dateSegment.text, isNot(contains('2026')));
      expect(dateSegment.text, isNot(contains('25')));
    });

    test('the caution segment warns first', () {
      final segments = build(buildFull());

      expect(
        segments.firstWhere((s) => s.id == 'caution').text,
        'خلي بالك. بيتضاف رسم تأخير.',
      );
    });

    test('a caution that already warns is not made to warn twice', () {
      final segments = build(
        PaperExplanation(
          title: 'إيصال',
          status: PaperStatus.success,
          paragraphs: const ['إيصال دفع.'],
          todo: const PaperTodo(required: false, text: 'احفظه.'),
          caution: const PaperCaution(text: 'خلي بالك من الميعاد.'),
        ),
      );

      expect(segments.last.text, 'خلي بالك من الميعاد.');
    });

    PaperExplanation withContact(String name, String phone) => PaperExplanation(
      title: 'إيصال',
      status: PaperStatus.success,
      paragraphs: const ['إيصال دفع.'],
      todo: const PaperTodo(required: false, text: 'احفظه.'),
      contact: PaperContact(name: name, phone: phone),
    );

    test('the contact segment says who to call, then the number', () {
      final segments = build(withContact('شركة الكهرباء', '01012345678'));

      expect(
        segments.last.text,
        'لو عايز تستفسر، كلّم شركة الكهرباء على رقم '
        '0 1 0، 1 2 3، 4 5 6، 7 8. '
        'وعندك زرار تتصل بيه على طول.',
      );
    });

    test('a short number is spoken digit by digit too', () {
      final segments = build(withContact('شركة الكهرباء', '121'));

      expect(segments.last.text, contains('على رقم 1 2 1. '));
    });

    test('a contact named by its purpose is not spoken as a person', () {
      final segments = build(withContact('للاستفسار', '0200001234'));

      expect(
        segments.last.text,
        'للاستفسار، اتصل على رقم 0 2 0، 0 0 0، 1 2 3 4. '
        'وعندك زرار تتصل بيه على طول.',
      );
    });

    test(
      'the place segment gives the address and the button for the driver',
      () {
        final segments = build(buildFull());

        expect(
          segments.firstWhere((s) => s.id == 'place').text,
          'هتروح فين؟ العنوان: شارع الجمهورية. '
          'وعندك زرار يكبّر العنوان للسواق.',
        );
      },
    );

    test(
      'a paper with only the two required cards yields exactly two segments',
      () {
        final segments = build(buildMinimal());

        expect(segments.length, 2);
        expect(segments.map((s) => s.id).toList(), ['explain', 'todo']);
      },
    );

    test(
      'null cards produce no segment; order is preserved among the rest',
      () {
        final explanation = PaperExplanation(
          title: 'إيصال',
          status: PaperStatus.success,
          paragraphs: const ['إيصال دفع.'],
          todo: const PaperTodo(required: false, text: 'احفظه.'),
          caution: const PaperCaution(text: 'خليك فاكر الميعاد.'),
          place: const PaperPlace(text: 'الفرع الرئيسي'),
        );

        final segments = build(explanation);

        expect(segments.map((s) => s.id).toList(), [
          'explain',
          'todo',
          'caution',
          'place',
        ]);
      },
    );

    test('a paper with every optional card null yields only two segments', () {
      final segments = build(buildMinimal());

      expect(segments.any((s) => s.id == 'date'), isFalse);
      expect(segments.any((s) => s.id == 'caution'), isFalse);
      expect(segments.any((s) => s.id == 'contact'), isFalse);
      expect(segments.any((s) => s.id == 'place'), isFalse);
    });

    test('multiple explain paragraphs join into exactly one segment', () {
      final segments = build(buildFull());

      expect(segments.where((s) => s.id == 'explain'), hasLength(1));
    });

    test('calling twice on the same paper yields byte-identical segments', () {
      final explanation = buildFull();

      expect(build(explanation), build(explanation));
    });

    test('the returned list is unmodifiable', () {
      final segments = build(buildFull());

      expect(() => segments.add(segments.first), throwsUnsupportedError);
    });
  });
}
