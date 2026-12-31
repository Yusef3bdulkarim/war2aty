import '../../../features/voice/domain/entities/narrator_voice.dart';
import '../narrator_voice_store.dart';

final class SetNarratorVoice {
  const SetNarratorVoice(this._store);

  final NarratorVoiceStore _store;

  Future<void> call(NarratorVoice voice) => _store.writeVoice(voice);
}
