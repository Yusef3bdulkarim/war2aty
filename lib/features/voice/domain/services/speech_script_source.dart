import '../../../../core/error/app_failure.dart';
import '../../../../core/result/result.dart';
import '../entities/speech_script.dart';
import '../entities/voice_segment.dart';

abstract interface class SpeechScriptSource {
  Future<Result<SpeechScript, AppFailure>> fetch(List<VoiceSegment> segments);
}
