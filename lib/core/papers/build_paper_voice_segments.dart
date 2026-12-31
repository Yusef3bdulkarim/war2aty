import '../../features/voice/domain/entities/voice_segment.dart';
import 'paper_contact.dart';
import 'paper_explanation.dart';
import 'phone_groups.dart';

final class BuildPaperVoiceSegments {
  const BuildPaperVoiceSegments();

  List<VoiceSegment> call(PaperExplanation explanation) {
    final segments = <VoiceSegment>[
      VoiceSegment(id: 'explain', text: _explainText(explanation)),
      VoiceSegment(
        id: 'todo',
        text: 'المفروض تعمل إيه؟ ${explanation.todo.text}',
      ),
    ];

    final date = explanation.date;
    if (date != null) {
      segments.add(VoiceSegment(id: 'date', text: 'عندك ميعاد. ${date.text}'));
    }

    final caution = explanation.caution;
    if (caution != null) {
      segments.add(
        VoiceSegment(id: 'caution', text: _cautionText(caution.text)),
      );
    }

    final contact = explanation.contact;
    if (contact != null) {
      segments.add(VoiceSegment(id: 'contact', text: _contactText(contact)));
    }

    final place = explanation.place;
    if (place != null) {
      segments.add(VoiceSegment(id: 'place', text: _placeText(place.text)));
    }

    return List.unmodifiable(segments);
  }

  String _explainText(PaperExplanation explanation) =>
      'هشرحلك الورقة. ${explanation.title}. ${explanation.paragraphs.join(' ')}';

  String _cautionText(String text) =>
      text.startsWith(_beware) ? text : '$_beware. $text';

  String _contactText(PaperContact contact) {
    final name = contact.name;
    final number = phoneGroups(
      contact.phone,
    ).map((group) => group.split('').join(' ')).join('، ');
    final whoToCall = name.startsWith(_forThePurposeOf)
        ? '$name، اتصل على رقم $number.'
        : 'لو عايز تستفسر، كلّم $name على رقم $number.';
    return '$whoToCall وعندك زرار تتصل بيه على طول.';
  }

  String _placeText(String text) {
    final address = text.endsWith('.') ? text : '$text.';
    return 'هتروح فين؟ العنوان: $address وعندك زرار يكبّر العنوان للسواق.';
  }

  static const _beware = 'خلي بالك';
  static const _forThePurposeOf = 'لل';
}
