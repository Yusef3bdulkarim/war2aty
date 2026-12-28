import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:war2aty/core/localization/app_localizations.dart';
import 'package:war2aty/core/theme/app_theme.dart';
import 'package:war2aty/core/voice/just_audio_fixed_line_player.dart';
import 'package:war2aty/core/voice/narrator_voice_store.dart';
import 'package:war2aty/core/voice/usecases/get_narrator_voice.dart';
import 'package:war2aty/core/voice/usecases/speak_fixed_line.dart';
import 'package:war2aty/features/intro_video/data/services/just_audio_film_sound_player.dart';
import 'package:war2aty/features/intro_video/domain/entities/video_scene.dart';
import 'package:war2aty/features/intro_video/domain/usecases/play_film_sound.dart';
import 'package:war2aty/features/intro_video/presentation/cubit/video_player_cubit.dart';
import 'package:war2aty/features/intro_video/presentation/cubit/video_player_state.dart';
import 'package:war2aty/features/intro_video/presentation/screens/intro_film_screen.dart';
import 'package:war2aty/features/voice/domain/entities/narrator_voice.dart';

final _lines = JustAudioFixedLinePlayer();

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: AppLocalizations.arabic,
      theme: AppTheme.light(),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.delegates,
      home: const _Probe(),
    ),
  );
}

class _OneVoice implements NarratorVoiceStore {
  const _OneVoice(this._voice);

  final NarratorVoice _voice;

  @override
  Future<NarratorVoice?> readVoice() async => _voice;

  @override
  Future<void> writeVoice(NarratorVoice voice) async {}
}

class _Probe extends StatefulWidget {
  const _Probe();

  @override
  State<_Probe> createState() => _ProbeState();
}

class _ProbeState extends State<_Probe> {
  final List<FrameTiming> _frames = [];
  NarratorVoice? _playing = NarratorVoice.female;
  String _step = 'opening';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addTimingsCallback(_frames.addAll);
  }

  void _report(String next) {
    final frames = [..._frames];
    _frames.clear();
    final step = _step;
    _step = next;
    if (frames.length < 2) return;
    double milliseconds(Duration duration) => duration.inMicroseconds / 1000;
    final starts = [
      for (final frame in frames)
        frame.timestampInMicroseconds(FramePhase.vsyncStart) / 1000,
    ];
    final gaps = [
      for (var i = 1; i < starts.length; i++) starts[i] - starts[i - 1],
    ];
    final period = ([...gaps]..sort())[gaps.length ~/ 2];
    double worst(Iterable<double> values) =>
        values.fold(0, (highest, value) => value > highest ? value : highest);
    debugPrint(
      'PROBE $step frames=${frames.length} '
      'period=${period.toStringAsFixed(1)} '
      'dropped=${gaps.where((gap) => gap > period * 1.5).length} '
      'worstBuild=${worst(frames.map((f) => milliseconds(f.buildDuration))).toStringAsFixed(1)} '
      'worstRaster=${worst(frames.map((f) => milliseconds(f.rasterDuration))).toStringAsFixed(1)} '
      'worstGap=${worst(gaps).toStringAsFixed(1)}',
    );
  }

  void _play(NarratorVoice voice) => setState(() => _playing = voice);

  @override
  Widget build(BuildContext context) {
    final voice = _playing;
    if (voice == null) return _Again(onPlay: _play);

    final narrator = GetNarratorVoice(_OneVoice(voice));
    return BlocProvider(
      create: (_) => VideoPlayerCubit(
        speak: SpeakFixedLine(_lines, narrator),
        playSound: PlayFilmSound(JustAudioFilmSoundPlayer()),
        getNarratorVoice: narrator,
        scenes: VideoScene.values,
      ),
      child: BlocListener<VideoPlayerCubit, VideoPlayerState>(
        listener: (_, state) => _report(switch (state) {
          VideoPlayerShowing(:final scene) => '${voice.name}/${scene.name}',
          VideoPlayerEnded() => 'ended',
        }),
        child: IntroFilmScreen(onEnded: () => setState(() => _playing = null)),
      ),
    );
  }
}

class _Again extends StatelessWidget {
  const _Again({required this.onPlay});

  final ValueChanged<NarratorVoice> onPlay;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 24,
        children: [
          for (final (voice, label) in const [
            (NarratorVoice.female, 'شغّل الفيديو بصوت الست'),
            (NarratorVoice.male, 'شغّل الفيديو بصوت الراجل'),
          ])
            FilledButton(
              onPressed: () => onPlay(voice),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(label, style: const TextStyle(fontSize: 20)),
              ),
            ),
        ],
      ),
    ),
  );
}
