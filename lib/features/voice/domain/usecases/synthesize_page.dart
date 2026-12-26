import 'dart:typed_data';

import '../../../../core/error/app_failure.dart';
import '../../../../core/result/result.dart';
import '../../../../core/voice/usecases/get_narrator_voice.dart';
import '../entities/speech_script.dart';
import '../entities/synthesized_page.dart';
import '../services/speech_synthesizer.dart';
import 'build_exact_card_spans.dart';

final class SynthesizePage {
  const SynthesizePage(
    this._synthesizer,
    this._getNarratorVoice, [
    this._buildSpans = const BuildExactCardSpans(),
  ]);

  final SpeechSynthesizer _synthesizer;
  final GetNarratorVoice _getNarratorVoice;
  final BuildExactCardSpans _buildSpans;

  Future<Result<SynthesizedPage, AppFailure>> call(
    SpeechScript script, {
    required double speed,
    required bool Function() isStillWanted,
  }) async {
    if (script.hasNothingToRead) return const Err(TtsFailure());
    try {
      final voice = await _getNarratorVoice();
      final pcm = BytesBuilder(copy: false);
      final spoken = <SpokenSentence>[];
      final sentenceEnds = <Duration>[];

      for (final (:cardId, :sentence) in script.sentencesInOrder) {
        if (!isStillWanted()) return const Err(TtsFailure());
        final synthesized = await _synthesizer.synthesize(
          sentence,
          voice: voice,
          speed: speed,
        );
        switch (synthesized) {
          case Ok(:final value):
            pcm.add(value.pcm);
            spoken.add((cardId: cardId, duration: value.duration));
            sentenceEnds.add(
              (sentenceEnds.lastOrNull ?? Duration.zero) + value.duration,
            );
          case Err(:final failure):
            return Err(failure);
        }
      }

      return Ok(
        SynthesizedPage(
          pcm: pcm.takeBytes(),
          format: _synthesizer.format,
          speed: speed,
          sentenceEnds: List.unmodifiable(sentenceEnds),
          spans: _buildSpans(spoken),
        ),
      );
    } on Object {
      return const Err(TtsFailure());
    }
  }
}
