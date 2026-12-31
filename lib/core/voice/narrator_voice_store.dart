import '../../features/voice/domain/entities/narrator_voice.dart';

abstract interface class NarratorVoiceStore {
  Future<NarratorVoice?> readVoice();

  Future<void> writeVoice(NarratorVoice voice);
}
