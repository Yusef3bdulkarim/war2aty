import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

const double _radius = 22;
const double _border = 1.5;

class HomeCard extends StatelessWidget {
  const HomeCard({required this.onTap, required this.child, super.key});

  final VoidCallback? onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Material(
      color: colors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(_radius),
        side: BorderSide(color: colors.border, width: _border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(onTap: onTap, excludeFromSemantics: true, child: child),
    );
  }
}
