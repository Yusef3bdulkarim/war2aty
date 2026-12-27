import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../screens/launch_screen.dart';

const Duration kLaunchLightDuration = Duration(milliseconds: 600);

const double _artSide = 384;
const List<Offset> _nodes = [
  Offset(192, 98),
  Offset(155, 153),
  Offset(220, 187),
  Offset(192, 33),
  Offset(272, 80),
];
const double _glowRadius = 28;
const Color _glowCore = Color(0xFFFFE9B0);
const Color _glowRim = Color(0xFFFFD27A);

const Curve _rising = Cubic(0.2, 0.7, 0.2, 1);

class LaunchLight extends StatefulWidget {
  const LaunchLight({required this.onFinished, super.key});

  final VoidCallback? onFinished;

  @override
  State<LaunchLight> createState() => _LaunchLightState();
}

class _LaunchLightState extends State<LaunchLight>
    with SingleTickerProviderStateMixin {
  late final AnimationController _light = AnimationController(
    vsync: this,
    duration: kLaunchLightDuration,
  )..addStatusListener(_onStatus);

  bool _isStarted = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_isStarted) return;
    _isStarted = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _light.value = 1;
    } else {
      unawaited(_light.forward().orCancel.catchError((_) {}));
    }
  }

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) widget.onFinished?.call();
  }

  @override
  void dispose() {
    _light.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        foregroundPainter: _GlowPainter(_light),
        child: Image.asset(
          kBrandMarkAsset,
          width: kSplashMarkSize,
          height: kSplashMarkSize,
          excludeFromSemantics: true,
        ),
      ),
    );
  }
}

class _GlowPainter extends CustomPainter {
  _GlowPainter(this.light) : super(repaint: light);

  static const int _betweenGlowsMs = 60;
  static const int _riseMs = 120;
  static const int _lifeMs = 360;

  final Animation<double> light;

  double _strengthOf(int node) {
    final elapsed =
        light.value * kLaunchLightDuration.inMilliseconds -
        node * _betweenGlowsMs;
    if (elapsed <= 0 || elapsed >= _lifeMs) return 0;
    if (elapsed < _riseMs) return _rising.transform(elapsed / _riseMs);
    return 1 - (elapsed - _riseMs) / (_lifeMs - _riseMs);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(size.width, size.height) / _artSide;
    for (final (index, node) in _nodes.indexed) {
      final strength = _strengthOf(index);
      if (strength == 0) continue;
      final glow = Rect.fromCircle(
        center: node * scale,
        radius: _glowRadius * scale,
      );
      canvas.drawOval(
        glow,
        Paint()
          ..blendMode = BlendMode.screen
          ..shader = RadialGradient(
            colors: [
              _glowCore.withValues(alpha: strength),
              _glowRim.withValues(alpha: 0.75 * strength),
              _glowRim.withValues(alpha: 0),
            ],
            stops: const [0, 0.35, 1],
          ).createShader(glow),
      );
    }
  }

  @override
  bool shouldRepaint(_GlowPainter oldDelegate) => oldDelegate.light != light;
}
