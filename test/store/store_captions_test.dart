import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'store_captions.dart';

/// F27-T21 · The Play Store taglines are user-facing copy, and are held to the
/// same rules as the app's own.
void main() {
  String all(StoreCaption c) => c.headline;

  for (final listing in kStoreListings) {
    test('the $listing folder holds exactly the captioned pictures', () {
      final onDisk = Directory('store/screenshots/$listing')
          .listSync()
          .whereType<File>()
          .map((file) => file.uri.pathSegments.last)
          .toSet();

      expect(onDisk, {for (final c in kStoreCaptions) '${c.file}.png'});
      expect(kStoreCaptions.length, lessThanOrEqualTo(8));
    });
  }

  test('the pictures are drawn with these words, in this order', () {
    final page = File(
      'docs/design/F44-store/tools/full.html',
    ).readAsStringSync();
    final words = RegExp(r'const say=\[(.*?)\];').firstMatch(page)!.group(1)!;
    final drawn = RegExp("'(.*?)'")
        .allMatches(words)
        .map(
          (match) => match
              .group(1)!
              .replaceAll('<br>', ' ')
              .replaceAll(RegExp('<[^>]*>'), ''),
        );

    expect(drawn, kStoreCaptions.map((c) => c.headline));
  });

  test('no tagline claims the photo or the text goes unseen (§7)', () {
    // The same retired claims `app_strings_test` and `legal_pages_test` ban.
    const banned = [
      'محدش بيشوف',
      'محدش بيقرا',
      'مايشوفهاش حد',
      'مايقراهوش حد',
      'مش بتطلع من الموبايل',
      'متطلعش من الموبايل',
    ];
    for (final caption in kStoreCaptions) {
      for (final phrase in banned) {
        expect(all(caption), isNot(contains(phrase)), reason: caption.file);
      }
    }
  });

  test('no tagline names a provider (§7)', () {
    const providers = [
      'Azure',
      'Google',
      'Gemini',
      'Mistral',
      'Groq',
      'OpenAI',
    ];
    for (final caption in kStoreCaptions) {
      for (final name in providers) {
        expect(
          all(caption).toLowerCase(),
          isNot(contains(name.toLowerCase())),
          reason: caption.file,
        );
      }
    }
  });

  test('no tagline makes a claim Google asks screenshots not to make', () {
    // Play's screenshot guidelines: avoid content suggesting store
    // performance, rankings, testimonials or pricing. «مجاني» is pricing.
    const promotional = ['مجان', 'الأفضل', 'أفضل', 'رقم 1', '#1', 'الأول'];
    for (final caption in kStoreCaptions) {
      for (final word in promotional) {
        expect(all(caption), isNot(contains(word)), reason: caption.file);
      }
    }
  });

  test('no caption carries tashkeel', () {
    for (final caption in kStoreCaptions) {
      expect(
        caption.headline,
        isNot(matches(RegExp('[\\u064B-\\u0652]'))),
        reason: caption.file,
      );
    }
  });
}
