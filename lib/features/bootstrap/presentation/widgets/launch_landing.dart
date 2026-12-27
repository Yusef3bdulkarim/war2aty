import 'dart:ui';

import 'package:flutter/material.dart';

import '../../../../core/icons/stroke_icon.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/camera_tile.dart';
import '../screens/launch_screen.dart';

const Duration kLaunchLandingDuration = Duration(milliseconds: 550);

const Curve _shrinking = Cubic(0.3, 0.05, 0.15, 1);

class LaunchLanding extends StatelessWidget {
  const LaunchLanding({
    required this.progress,
    required this.tile,
    required this.launchScreen,
    super.key,
  });

  final Animation<double> progress;
  final Rect tile;
  final Widget launchScreen;

  Animation<double> _between(int startMs, int endMs, [Curve? curve]) {
    final total = kLaunchLandingDuration.inMilliseconds;
    return CurveTween(
      curve: Interval(
        startMs / total,
        endMs / total,
        curve: curve ?? Curves.linear,
      ),
    ).animate(progress);
  }

  @override
  Widget build(BuildContext context) {
    final shrink = _between(80, 550, _shrinking);
    final glyph = _between(140, 300);

    return Directionality(
      textDirection: TextDirection.ltr,
      child: Stack(
        fit: StackFit.expand,
        children: [
          FadeTransition(
            opacity: ReverseAnimation(_between(200, 550)),
            child: ColoredBox(color: AppColors.light.surface),
          ),
          ClipPath(
            clipper: _TileClipper(shrink, tile),
            child: Stack(
              fit: StackFit.expand,
              children: [
                const ColoredBox(color: kLaunchBackground),
                FadeTransition(
                  opacity: ReverseAnimation(_between(0, 140)),
                  child: launchScreen,
                ),
              ],
            ),
          ),
          LayoutBuilder(
            builder: (context, constraints) => AnimatedBuilder(
              animation: shrink,
              builder: (context, child) => Transform.translate(
                offset: Offset.lerp(
                  Offset.zero,
                  tile.center - constraints.biggest.center(Offset.zero),
                  shrink.value,
                )!,
                child: child,
              ),
              child: Center(
                child: FadeTransition(
                  opacity: glyph,
                  child: StrokeIcon(
                    StrokeGlyph.camera,
                    color: AppColors.light.onBrand,
                    size: kCameraTileIcon,
                    strokeWidth: kCameraTileIconStroke,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TileClipper extends CustomClipper<Path> {
  _TileClipper(this.shrink, this.tile) : super(reclip: shrink);

  final Animation<double> shrink;
  final Rect tile;

  @override
  Path getClip(Size size) => Path()
    ..addRRect(
      RRect.fromRectAndRadius(
        Rect.lerp(Offset.zero & size, tile, shrink.value)!,
        Radius.circular(lerpDouble(0, kCameraTileRadius, shrink.value)!),
      ),
    );

  @override
  bool shouldReclip(_TileClipper oldClipper) =>
      oldClipper.shrink != shrink || oldClipper.tile != tile;
}
