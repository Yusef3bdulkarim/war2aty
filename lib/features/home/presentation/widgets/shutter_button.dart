import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/icons/stroke_icon.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';

const double shutterSize = 200;
const double _rimWidth = 8;
const double _rimGap = 10;
const double _iconSize = 60;
const double _labelWidth = 92;
const double _pulseWidth = 3;
const double _pulseGrowth = 0.4;
const double _pulseOpacity = 0.6;
const Duration _pulseCycle = Duration(milliseconds: 1800);

class ShutterButton extends StatelessWidget {
  const ShutterButton({required this.onPressed, super.key});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final label = context.strings.homeScanTitle;

    return SizedBox.square(
      dimension: shutterSize,
      child: Stack(
        fit: StackFit.expand,
        clipBehavior: Clip.none,
        children: [
          if (!MediaQuery.disableAnimationsOf(context)) const _Pulse(),
          Semantics(
            button: true,
            label: label,
            onTap: onPressed,
            excludeSemantics: true,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: colors.surface,
                shape: BoxShape.circle,
                border: Border.all(
                  color: colors.brandPrimary,
                  width: _rimWidth,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(_rimWidth + _rimGap),
                child: Material(
                  color: colors.brandPrimary,
                  shape: const CircleBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: onPressed,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        StrokeIcon(
                          StrokeGlyph.camera,
                          color: colors.onBrand,
                          size: _iconSize,
                        ),
                        SizedBox(
                          width: _labelWidth,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                maxWidth: MediaQuery.textScalerOf(
                                  context,
                                ).scale(_labelWidth),
                              ),
                              child: Text(
                                label,
                                textAlign: TextAlign.center,
                                style: AppTypography.labelCard.copyWith(
                                  fontSize: 15,
                                  color: colors.onBrand,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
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

class _Pulse extends StatefulWidget {
  const _Pulse();

  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _pulseCycle,
  );
  late final Animation<double> _progress = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOut,
  );

  @override
  void initState() {
    super.initState();
    unawaited(_controller.repeat().orCancel.catchError((_) {}));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ring = DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: AppColors.of(context).mint,
          width: _pulseWidth,
        ),
      ),
    );

    return RepaintBoundary(
      child: ScaleTransition(
        scale: Tween<double>(
          begin: 1,
          end: 1 + _pulseGrowth,
        ).animate(_progress),
        child: FadeTransition(
          opacity: Tween<double>(
            begin: _pulseOpacity,
            end: 0,
          ).animate(_progress),
          child: ring,
        ),
      ),
    );
  }
}
