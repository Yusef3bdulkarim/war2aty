import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../screens/launch_screen.dart';

const Duration kLaunchLightDuration = Duration(milliseconds: 1130);

const double _artSide = 384;
const Offset _networkCentre = Offset(192, 98);
const double _litRadius = 420;
const double _solidLight = 0.7;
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
const double _pulseGrowth = 0.05;

const Curve _spreading = Cubic(0.3, 0.05, 0.15, 1);
const Curve _settling = Cubic(0.2, 0.7, 0.2, 1);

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
  late final Animation<double> _spread = _between(0, 900, _spreading);
  late final Animation<double> _scale = TweenSequence<double>([
    TweenSequenceItem(tween: ConstantTween(1), weight: 650),
    TweenSequenceItem(
      tween: Tween<double>(
        begin: 1,
        end: 1 + _pulseGrowth,
      ).chain(CurveTween(curve: _settling)),
      weight: 220,
    ),
    TweenSequenceItem(
      tween: Tween<double>(
        begin: 1 + _pulseGrowth,
        end: 1,
      ).chain(CurveTween(curve: _settling)),
      weight: 260,
    ),
  ]).animate(_light);

  bool _isStarted = false;

  Animation<double> _between(int startMs, int endMs, Curve curve) {
    final total = kLaunchLightDuration.inMilliseconds;
    return CurveTween(
      curve: Interval(startMs / total, endMs / total, curve: curve),
    ).animate(_light);
  }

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
      child: ScaleTransition(
        scale: _scale,
        child: SizedBox.square(
          dimension: kSplashMarkSize,
          child: Stack(
            fit: StackFit.expand,
            clipBehavior: Clip.none,
            children: [
              const _Mark(opacity: kUnlitMarkOpacity),
              AnimatedBuilder(
                animation: _spread,
                child: const _Mark(),
                builder: (_, mark) => _LitMark(spread: _spread.value, mark!),
              ),
              CustomPaint(painter: _GlowPainter(_light)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Mark extends StatelessWidget {
  const _Mark({this.opacity = 1});

  final double opacity;

  @override
  Widget build(BuildContext context) => Image.asset(
    kBrandMarkAsset,
    width: kSplashMarkSize,
    height: kSplashMarkSize,
    opacity: AlwaysStoppedAnimation(opacity),
    excludeFromSemantics: true,
  );
}

class _LitMark extends StatelessWidget {
  const _LitMark(this.mark, {required this.spread});

  final Widget mark;
  final double spread;

  @override
  Widget build(BuildContext context) {
    if (spread <= 0) return const SizedBox.shrink();
    if (spread >= 1) return mark;
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (bounds) => RadialGradient(
        center: Alignment(
          _networkCentre.dx / (_artSide / 2) - 1,
          _networkCentre.dy / (_artSide / 2) - 1,
        ),
        radius: spread * _litRadius / _artSide,
        colors: const [Colors.white, Colors.white, Colors.transparent],
        stops: const [0, _solidLight, 1],
      ).createShader(bounds),
      child: mark,
    );
  }
}

class _GlowPainter extends CustomPainter {
  _GlowPainter(this.light) : super(repaint: light);

  static const int _firstGlowMs = 50;
  static const int _betweenGlowsMs = 70;
  static const int _riseMs = 140;
  static const int _lifeMs = 480;

  final Animation<double> light;

  double _strengthOf(int node) {
    final elapsed =
        light.value * kLaunchLightDuration.inMilliseconds -
        (_firstGlowMs + node * _betweenGlowsMs);
    if (elapsed <= 0 || elapsed >= _lifeMs) return 0;
    if (elapsed < _riseMs) return _settling.transform(elapsed / _riseMs);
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
