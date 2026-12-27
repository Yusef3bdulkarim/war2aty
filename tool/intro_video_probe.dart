import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:war2aty/core/theme/app_theme.dart';
import 'package:war2aty/core/voice/just_audio_fixed_line_player.dart';
import 'package:war2aty/core/voice/voice_line.dart';
import 'package:war2aty/features/intro_video/presentation/scenes/paper_scene.dart';
import 'package:war2aty/features/intro_video/presentation/widgets/paper_on_table.dart';
import 'package:war2aty/features/voice/domain/entities/narrator_voice.dart';

const int _measuredRuns = 6;

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: const _Probe(),
    ),
  );
}

class _Probe extends StatefulWidget {
  const _Probe();

  @override
  State<_Probe> createState() => _ProbeState();
}

class _ProbeState extends State<_Probe> with SingleTickerProviderStateMixin {
  late final AnimationController _progress = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  );
  final _player = JustAudioFixedLinePlayer();
  final List<FrameTiming> _frames = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addTimingsCallback(_frames.addAll);
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_measure()));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeTimingsCallback(_frames.addAll);
    _progress.dispose();
    unawaited(_player.dispose());
    super.dispose();
  }

  Future<void> _measure() async {
    await PaperOnTable.precache(context);
    for (var run = 1; run <= _measuredRuns && mounted; run++) {
      final voice = NarratorVoice.values[run % NarratorVoice.values.length];
      _progress.reset();
      await Future<void>.delayed(const Duration(milliseconds: 1200));
      _frames.clear();
      final moving = _progress.forward().orCancel;
      await Future<void>.delayed(const Duration(milliseconds: 400));
      await _player.play(VoiceLine.videoPaper.assetPathIn(voice), owner: this);
      await moving;
      await Future<void>.delayed(const Duration(milliseconds: 1200));
      _report(run, voice);
    }
    debugPrint('PROBE done');
  }

  void _report(int run, NarratorVoice voice) {
    final refreshRate = PlatformDispatcher.instance.displays.first.refreshRate;
    double milliseconds(Duration duration) => duration.inMicroseconds / 1000;
    final build = [for (final f in _frames) milliseconds(f.buildDuration)];
    final raster = [for (final f in _frames) milliseconds(f.rasterDuration)];
    final starts = [
      for (final f in _frames)
        f.timestampInMicroseconds(FramePhase.vsyncStart) / 1000,
    ];
    final gaps = [
      for (var i = 1; i < starts.length; i++) starts[i] - starts[i - 1],
    ];
    final budget = gaps.isEmpty
        ? 1000 / refreshRate
        : ([...gaps]..sort())[gaps.length ~/ 2];
    double worst(List<double> values) =>
        values.fold(0, (highest, v) => v > highest ? v : highest);
    int over(List<double> values, double limit) =>
        values.where((v) => v > limit).length;
    debugPrint(
      'PROBE run=$run voice=${voice.name} reportedHz=${refreshRate.round()} '
      'framePeriod=${budget.toStringAsFixed(1)} '
      'frames=${_frames.length} '
      'lateBuild=${over(build, budget)} lateRaster=${over(raster, budget)} '
      'skipped=${over(gaps, budget * 1.5)} '
      'worstBuild=${worst(build).toStringAsFixed(1)} '
      'worstRaster=${worst(raster).toStringAsFixed(1)} '
      'worstGap=${worst(gaps).toStringAsFixed(1)}',
    );
  }

  @override
  Widget build(BuildContext context) =>
      Scaffold(body: PaperScene(progress: _progress));
}
