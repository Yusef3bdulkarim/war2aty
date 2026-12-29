import 'package:flutter/material.dart';

import '../../../../core/icons/stroke_icon.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/forward_chevron.dart';

const double _gapBelow = 22;
const double _iconSize = 20;

class NotificationsOffRow extends StatelessWidget {
  const NotificationsOffRow({required this.onTap, super.key});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final strings = context.strings;

    return Padding(
      padding: const EdgeInsets.only(bottom: _gapBelow),
      child: MergeSemantics(
        child: Semantics(
          button: true,
          child: Material(
            color: colors.warningTint,
            shape: RoundedRectangleBorder(
              side: BorderSide(color: colors.warningBorder),
              borderRadius: BorderRadius.circular(AppRadii.lg),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 15,
                ),
                child: Row(
                  children: [
                    StrokeIcon(
                      StrokeGlyph.navReminders,
                      color: colors.warningInk,
                      size: _iconSize,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            strings.settingsNotificationsOffTitle,
                            style: AppTypography.bodyMedium.copyWith(
                              fontWeight: AppTypography.bold,
                              color: colors.warningInk,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            strings.settingsNotificationsOffMessage,
                            style: AppTypography.caption.copyWith(
                              color: colors.warningInk,
                            ),
                          ),
                        ],
                      ),
                    ),
                    ForwardChevron(color: colors.warningInk),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
