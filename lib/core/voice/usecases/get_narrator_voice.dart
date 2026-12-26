import '../../../features/voice/domain/entities/narrator_voice.dart';
import '../narrator_voice_store.dart';

final class GetNarratorVoice {
  const GetNarratorVoice(this._store);

  final NarratorVoiceStore _store;

  Future<NarratorVoice> call() async =>
      await _store.readVoice() ?? NarratorVoice.defaultVoice;
}
