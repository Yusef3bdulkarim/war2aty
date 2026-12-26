import '../../../features/voice/domain/entities/voice_segment.dart';
import '../../../features/voice/domain/services/speech_script_source.dart';
import '../../../features/voice/domain/services/speech_synthesizer.dart';
import '../../papers/build_paper_voice_segments.dart';
import '../../papers/paper_explanation.dart';

final class PreparePaperReading {
  const PreparePaperReading(
    this._synthesizer,
    this._scriptSource,
    this._buildSegments,
  );

  static const _wakeUpCall = [VoiceSegment(id: 'explain', text: 'ورقة')];

  final SpeechSynthesizer _synthesizer;
  final SpeechScriptSource _scriptSource;
  final BuildPaperVoiceSegments _buildSegments;

  Future<void> wakeNarrator() async {
    await (_synthesizer.prepare(), _scriptSource.fetch(_wakeUpCall)).wait;
  }

  Future<void> requestScript(PaperExplanation explanation) async {
    await _scriptSource.fetch(_buildSegments(explanation));
  }
}
