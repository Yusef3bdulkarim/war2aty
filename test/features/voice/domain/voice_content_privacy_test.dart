import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/features/voice/domain/entities/voice_segment.dart';

/// CLAUDE.md §7: the paper's words never reach a log.
///
/// The voice types carry the explanation itself, and `toString()` is what a
/// stray interpolation or a crash report actually prints — so each one is
/// asserted to describe its payload by size rather than by content. Written as
/// a test because the leak it prevents is invisible in review: a default
/// `toString()` would simply print the sentence.
void main() {
  const sentence = 'فاتورة الكهربا بتاعتك 250 جنيه، آخر ميعاد 20 نوفمبر';

  group('a segment of the page', () {
    test('describes itself by length, never by its text', () {
      const segment = VoiceSegment(id: 'explain', text: sentence);

      expect(segment.toString(), isNot(contains(sentence)));
      expect(segment.toString(), isNot(contains('250')));
      expect(segment.toString(), isNot(contains('نوفمبر')));
    });

    test('still says enough to debug with — the id and the size', () {
      const segment = VoiceSegment(id: 'explain', text: sentence);

      expect(segment.toString(), contains('explain'));
      expect(segment.toString(), contains('${sentence.length}'));
    });
  });
}
