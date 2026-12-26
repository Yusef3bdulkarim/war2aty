import 'package:flutter/material.dart';

import '../../../../core/icons/stroke_icon.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../capture_palette.dart';

// From `Waraqti.dc.html` → the `camPerm` sheet.
const double _sheetRadius = 26;
const double _sheetTop = 12;
const double _sheetSide = 24;
const double _sheetBottom = 34;
const double _handleWidth = 40;
const double _handleHeight = 5;
const double _iconBox = 64;
const double _iconRadius = 19;
const double _allowHeight = 64;
const double _allowRadius = 18;
const double _closeSize = 48;

class CameraPermissionSheet extends StatelessWidget {
  const CameraPermissionSheet({
    required this.isBlocked,
    required this.onAllow,
    required this.onDismiss,
    super.key,
  });

  /// Whether the OS has stopped prompting, which changes the message and the
  /// primary button from "allow" to "open settings".
  final bool isBlocked;

  final VoidCallback onAllow;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    final colors = AppColors.of(context);

    return Semantics(
      // The sheet is the whole point of this screen, so it is announced as a
      // dialog: assistive tech traps focus here rather than wandering into
      // the Home screen still visible behind the scrim.
      scopesRoute: true,
      explicitChildNodes: true,
      child: Material(
        // The scrim over the viewfinder backdrop the gate paints behind it.
        color: Color.alphaBlend(captureScrim, captureBackdrop),
        child: Stack(
          children: [
            // Tapping the scrim backs out, matching every other sheet in the
            // app. Excluded from semantics: assistive tech gets the explicit
            // "back" button instead of an unlabelled full-screen target.
            Positioned.fill(
              child: ExcludeSemantics(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onDismiss,
                ),
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: SingleChildScrollView(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: colors.card,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(_sheetRadius),
                    ),
                  ),
                  padding: const EdgeInsets.fromLTRB(
                    _sheetSide,
                    _sheetTop,
                    _sheetSide,
                    _sheetBottom,
                  ),
                  child: SafeArea(
                    top: false,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _GrabHandle(),
                        const SizedBox(height: 22),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const _CameraBadge(),
                            _CloseButton(onPressed: onDismiss),
                          ],
                        ),
                        const SizedBox(height: 18),
                        Text(
                          s.cameraPermissionTitle,
                          style: AppTypography.headlineMedium.copyWith(
                            fontSize: 20,
                            fontWeight: AppTypography.extraBold,
                            color: colors.ink,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          isBlocked
                              ? s.cameraPermissionBlockedMessage
                              : s.cameraPermissionMessage,
                          style: AppTypography.bodyMedium.copyWith(
                            fontWeight: AppTypography.medium,
                            color: colors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 22),
                        _AllowButton(
                          label: isBlocked
                              ? s.cameraPermissionOpenSettings
                              : s.cameraPermissionAllow,
                          glyph: isBlocked
                              ? StrokeGlyph.navSettings
                              : StrokeGlyph.camera,
                          onPressed: onAllow,
                        ),
                      ],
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

/// The short bar at the top of the sheet.
class _GrabHandle extends StatelessWidget {
  const _GrabHandle();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox(
        width: _handleWidth,
        height: _handleHeight,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.of(context).border,
            borderRadius: const BorderRadius.all(Radius.circular(3)),
          ),
        ),
      ),
    );
  }
}

/// The teal-tinted camera tile above the heading.
class _CameraBadge extends StatelessWidget {
  const _CameraBadge();

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Container(
      width: _iconBox,
      height: _iconBox,
      decoration: BoxDecoration(
        color: colors.surfaceTealAlt,
        borderRadius: BorderRadius.circular(_iconRadius),
      ),
      child: Center(
        child: StrokeIcon(
          StrokeGlyph.camera,
          color: colors.brandPrimary,
          size: 32,
          strokeWidth: 1.7,
        ),
      ),
    );
  }
}

class _CloseButton extends StatelessWidget {
  const _CloseButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return IconButton(
      onPressed: onPressed,
      tooltip: context.strings.actionBack,
      style: IconButton.styleFrom(
        backgroundColor: colors.surfaceAlt,
        foregroundColor: colors.textSecondary,
        fixedSize: const Size.square(_closeSize),
      ),
      icon: const Icon(Icons.close_rounded),
    );
  }
}

class _AllowButton extends StatelessWidget {
  const _AllowButton({
    required this.label,
    required this.glyph,
    required this.onPressed,
  });

  final String label;
  final StrokeGlyph glyph;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return SizedBox(
      width: double.infinity,
      child: TextButton.icon(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          backgroundColor: colors.brandPrimary,
          foregroundColor: colors.onBrand,
          minimumSize: const Size.fromHeight(_allowHeight),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(_allowRadius),
          ),
        ),
        icon: StrokeIcon(glyph, color: colors.onBrand),
        label: Text(
          label,
          textAlign: TextAlign.center,
          style: AppTypography.labelLarge.copyWith(
            fontSize: 18,
            fontWeight: AppTypography.bold,
          ),
        ),
      ),
    );
  }
}
