import 'dart:async';

import 'package:war2aty/core/error/app_failure.dart';
import 'package:war2aty/core/papers/usecases/save_paper_speech_script.dart';
import 'package:war2aty/core/result/result.dart';
import 'package:war2aty/core/voice/usecases/get_narrator_voice.dart';
import 'package:war2aty/core/voice/voice_playback_cubit.dart';
import 'package:war2aty/features/voice/domain/entities/voice_read_event.dart';
import 'package:war2aty/features/voice/domain/usecases/read_paper_aloud.dart';
import 'package:war2aty/features/voice/domain/usecases/replay_saved_audio.dart';
import 'package:war2aty/features/voice/domain/usecases/synthesize_page.dart';

import 'fakes.dart';
import 'voice_fakes.dart';

final class VoicePlaybackRig {
  VoicePlaybackRig() {
    cubit = VoicePlaybackCubit(
      ReadPaperAloud(
        scriptSource: _scriptSource,
        synthesizer: _synthesizer,
        getNarratorVoice: _narratorVoice,
        sink: _sink,
        deviceReader: _deviceReader,
      ),
      ReplaySavedAudio(player, SynthesizePage(_synthesizer, _narratorVoice)),
      SavePaperSpeechScript(papers),
    );
  }

  final papers = FakePapersRepository();
  final player = FakeSavedAudioPlayer();
  final _narratorVoice = GetNarratorVoice(FakeNarratorVoiceStore());
  final _scriptSource = FakeSpeechScriptSource();
  final _synthesizer = FakeSpeechSynthesizer()..hold = Completer<void>();
  final _sink = FakePcmSink();
  final _deviceReader = FakeDeviceVoiceReader();
  late final VoicePlaybackCubit cubit;

  int get readsStarted => _scriptSource.fetches;
  List<String> get replaysLoaded => player.loaded;

  Future<void> settle() async {
    for (var i = 0; i < 8; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  void readOnDeviceTier() {
    _sink.openResult = const Err<void, AppFailure>(AudioPlaybackFailure());
  }

  void emitDeviceEvent(VoiceReadEvent event) => _deviceReader.emit(event);

  void failReadWith(AppFailure failure) {
    _sink.openResult = Err<void, AppFailure>(failure);
    _deviceReader.finish(Err<Duration, AppFailure>(failure));
  }

  void finishRead() {
    final hold = _synthesizer.hold;
    if (hold != null && !hold.isCompleted) hold.complete();
  }

  Future<void> dispose() async {
    await cubit.close();
    await player.dispose();
    await papers.dispose();
    await _sink.dispose();
    await _deviceReader.dispose();
  }
}
