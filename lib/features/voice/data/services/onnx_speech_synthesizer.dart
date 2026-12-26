import 'dart:typed_data';

import 'package:flutter_onnxruntime/flutter_onnxruntime.dart';

import '../../../../core/error/app_failure.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/narrator_voice.dart';
import '../../domain/entities/pcm_format.dart';
import '../../domain/entities/speech_script.dart';
import '../../domain/entities/synthesized_sentence.dart';
import '../../domain/services/speech_synthesizer.dart';
import 'tiny_voca_audio.dart';

const String kVoiceModelAsset = 'assets/voice_model/tiny_voca.onnx';

final class OnnxSpeechSynthesizer implements SpeechSynthesizer {
  Future<OrtSession>? _sharedSession;

  @override
  PcmFormat get format => kTinyVocaFormat;

  @override
  Future<Result<void, AppFailure>> prepare() async {
    try {
      await _session();
      return const Ok(null);
    } catch (_) {
      return const Err(TtsFailure());
    }
  }

  @override
  Future<Result<SynthesizedSentence, AppFailure>> synthesize(
    SpeechSentence sentence, {
    required NarratorVoice voice,
    required double speed,
  }) async {
    try {
      return Ok(await _run(await _session(), sentence, voice, speed));
    } catch (_) {
      return const Err(TtsFailure());
    }
  }

  Future<OrtSession> _session() => _sharedSession ??= _load();

  Future<OrtSession> _load() async {
    try {
      return await OnnxRuntime().createSessionFromAsset(
        kVoiceModelAsset,
        options: OrtSessionOptions(intraOpNumThreads: 2, interOpNumThreads: 1),
      );
    } catch (_) {
      _sharedSession = null;
      rethrow;
    }
  }

  Future<SynthesizedSentence> _run(
    OrtSession session,
    SpeechSentence sentence,
    NarratorVoice voice,
    double speed,
  ) async {
    final nativeValues = <OrtValue>[];
    Future<OrtValue> tensor(TypedData data, List<int> shape) async {
      final value = await OrtValue.fromList(data, shape);
      nativeValues.add(value);
      return value;
    }

    try {
      final sentenceShape = [1, sentence.tokens.length];
      final outputs = await session.run({
        'tokens': await tensor(
          Int64List.fromList(sentence.tokens),
          sentenceShape,
        ),
        'stress': await tensor(
          Int64List.fromList(sentence.stress),
          sentenceShape,
        ),
        'voice': await tensor(Int64List.fromList([_modelVoiceId(voice)]), [1]),
        'speed': await tensor(Float32List.fromList([speed]), [1]),
      });
      nativeValues.addAll(outputs.values);

      final samples = await outputs['audio']!.asFlattenedList() as Float32List;
      final frames = await outputs['durations']!.asFlattenedList() as Int64List;
      return SynthesizedSentence(
        pcm: pcm16FromSamples(samples),
        format: kTinyVocaFormat,
        tokenDurations: durationsFromFrames(frames),
      );
    } finally {
      await Future.wait(nativeValues.map((value) => value.dispose()));
    }
  }

  static int _modelVoiceId(NarratorVoice voice) => switch (voice) {
    NarratorVoice.male => 0,
    NarratorVoice.female => 1,
  };
}
