import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/icons/stroke_icon.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_typography.dart';

const Size _artSize = Size(216, 188);
const Size _sheetSize = Size(134, 166);
const Offset _backSheetOffset = Offset(14, 4);
const Offset _frontSheetOffset = Offset(40, 22);
const double _backSheetTilt = -7 * math.pi / 180;
const double _sheetRadius = 18;
const double _cameraTile = 84;
const double _cameraRadius = 26;
const double _cameraRim = 6;
const double _buttonMaxWidth = 280;
const double _buttonHeight = 60;
const Duration _fanDuration = Duration(seconds: 1);
const Duration _writingCycle = Duration(seconds: 6);
const Curve _writtenThenErased = Interval(0.88, 1);
const List<_SheetLine> _sheetLines = [
  _SheetLine(widthFactor: 0.7, height: 10, writing: Interval(0, 0.16)),
  _SheetLine(widthFactor: 1, height: 8, writing: Interval(0.04, 0.2)),
  _SheetLine(widthFactor: 0.85, height: 8, writing: Interval(0.08, 0.24)),
];

class PapersEmptyState extends StatelessWidget {
  const PapersEmptyState({required this.onScan, super.key});

  final VoidCallback onScan;

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final colors = AppColors.of(context);

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        GestureDetector(
          onTap: onScan,
          excludeFromSemantics: true,
          child: const ExcludeSemantics(child: PapersEmptyArt()),
        ),
        const SizedBox(height: 30),
        Text(
          strings.documentsEmptyTitle,
          textAlign: TextAlign.center,
          style: AppTypography.titleLarge.copyWith(
            fontSize: 21,
            fontWeight: AppTypography.extraBold,
            color: colors.ink,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          strings.documentsEmptySubtitle,
          textAlign: TextAlign.center,
          style: AppTypography.bodyMedium.copyWith(
            fontSize: 16,
            fontWeight: AppTypography.medium,
            color: colors.textCaption,
          ),
        ),
        const SizedBox(height: 28),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _buttonMaxWidth),
          child: FilledButton(
            onPressed: onScan,
            style: FilledButton.styleFrom(
              backgroundColor: colors.brandPrimary,
              foregroundColor: colors.onBrand,
              minimumSize: const Size.fromHeight(_buttonHeight),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadii.lg),
              ),
              textStyle: AppTypography.labelLarge.copyWith(fontSize: 18),
            ),
            child: Text(strings.documentsEmptyCta, textAlign: TextAlign.center),
          ),
        ),
      ],
    );
  }
}

class PapersEmptyArt extends StatefulWidget {
  const PapersEmptyArt({super.key});

  @override
  State<PapersEmptyArt> createState() => _PapersEmptyArtState();
}

class _PapersEmptyArtState extends State<PapersEmptyArt>
    with TickerProviderStateMixin {
  late final AnimationController _fan;
  late final AnimationController _writing;

  @override
  void initState() {
    super.initState();
    _fan = AnimationController(vsync: this, duration: _fanDuration);
    _writing = AnimationController(vsync: this, duration: _writingCycle);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _fan.value = 1;
      _writing
        ..stop()
        ..value = 0.5;
    } else if (!_writing.isAnimating) {
      unawaited(_fan.forward().orCancel.catchError((_) {}));
      unawaited(_writing.repeat().orCancel.catchError((_) {}));
    }
  }

  @override
  void dispose() {
    _fan.dispose();
    _writing.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return RepaintBoundary(
      child: SizedBox.fromSize(
        size: _artSize,
        child: Stack(
          children: [
            AnimatedBuilder(
              animation: _fan,
              builder: (context, sheet) {
                final spread = Curves.easeOutCubic.transform(_fan.value);
                final offset = Offset.lerp(
                  _frontSheetOffset,
                  _backSheetOffset,
                  spread,
                )!;
                return Positioned(
                  left: offset.dx,
                  top: offset.dy,
                  child: Transform.rotate(
                    angle: _backSheetTilt * spread,
                    child: sheet,
                  ),
                );
              },
              child: const _Sheet(),
            ),
            Positioned(
              left: _frontSheetOffset.dx,
              top: _frontSheetOffset.dy,
              child: _Sheet(child: _WrittenLines(writing: _writing)),
            ),
            Positioned(
              right: 0,
              bottom: 0,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(
                    _cameraRadius + _cameraRim,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(_cameraRim),
                  child: Container(
                    width: _cameraTile,
                    height: _cameraTile,
                    decoration: BoxDecoration(
                      color: colors.brandPrimary,
                      borderRadius: BorderRadius.circular(_cameraRadius),
                    ),
                    child: Center(
                      child: StrokeIcon(
                        StrokeGlyph.camera,
                        color: colors.onBrand,
                        size: 42,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Sheet extends StatelessWidget {
  const _Sheet({this.child});

  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Container(
      width: _sheetSize.width,
      height: _sheetSize.height,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(_sheetRadius),
        border: Border.all(color: colors.border, width: 1.5),
      ),
      child: child,
    );
  }
}

class _SheetLine {
  const _SheetLine({
    required this.widthFactor,
    required this.height,
    required this.writing,
  });

  final double widthFactor;
  final double height;
  final Interval writing;
}

class _WrittenLines extends StatelessWidget {
  const _WrittenLines({required this.writing});

  final Animation<double> writing;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return FadeTransition(
      opacity: ReverseAnimation(
        CurvedAnimation(parent: writing, curve: _writtenThenErased),
      ),
      child: AnimatedBuilder(
        animation: writing,
        builder: (context, _) => Column(
          spacing: 13,
          children: [
            for (final (index, line) in _sheetLines.indexed)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: FractionallySizedBox(
                  widthFactor:
                      line.widthFactor * line.writing.transform(writing.value),
                  child: Container(
                    height: line.height,
                    decoration: BoxDecoration(
                      color: index == 0
                          ? colors.brandPrimary
                          : colors.borderCool,
                      borderRadius: BorderRadius.circular(AppRadii.xs),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
