import '../../../../core/error/app_failure.dart';
import '../../../../core/result/result.dart';
import '../entities/narrator_voice.dart';
import '../entities/speech_script.dart';
import '../entities/synthesized_sentence.dart';

abstract interface class SpeechSynthesizer {
  Future<Result<void, AppFailure>> prepare();

  Future<Result<SynthesizedSentence, AppFailure>> synthesize(
    SpeechSentence sentence, {
    required NarratorVoice voice,
    required double speed,
  });
}
