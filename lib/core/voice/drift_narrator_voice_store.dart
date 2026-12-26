import '../../features/voice/domain/entities/narrator_voice.dart';
import '../database/app_database.dart';
import 'narrator_voice_store.dart';

final class DriftNarratorVoiceStore implements NarratorVoiceStore {
  const DriftNarratorVoiceStore(this._db);

  static const String _key = 'narrator_voice';

  final AppDatabase _db;

  @override
  Future<NarratorVoice?> readVoice() async {
    final stored = await _db.getSetting(_key);
    for (final voice in NarratorVoice.values) {
      if (voice.name == stored) return voice;
    }
    return null;
  }

  @override
  Future<void> writeVoice(NarratorVoice voice) =>
      _db.setSetting(_key, voice.name);
}
