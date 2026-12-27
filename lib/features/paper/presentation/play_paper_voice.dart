import '../../../core/voice/voice_playback_cubit.dart';
import 'models/paper_voice_start.dart';

extension PlayPaperVoice on VoicePlaybackCubit {
  Future<void> play(PaperVoiceStart start) => switch (start) {
    ReadPaperAloudFromStart(:final audioId, :final segments) => readAloud(
      segments: segments,
      audioId: audioId,
    ),
    ReplaySavedReading(:final audioId, :final spans) => replay(
      audioId: audioId,
      spans: spans,
    ),
    ReplaySpeechScript(:final audioId, :final segments, :final script) =>
      replayScript(audioId: audioId, segments: segments, script: script),
  };
}
