import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

const double sceneSegmentsHeight = 4;
const double _segmentGap = 4;
const double _waitingOpacity = 0.35;

class SceneSegments extends StatelessWidget {
  const SceneSegments({required this.index, required this.count, super.key});

  final int index;
  final int count;

  @override
  Widget build(BuildContext context) {
    final color = AppColors.of(context).onBrand;

    return ExcludeSemantics(
      child: Row(
        children: [
          for (var i = 0; i < count; i++) ...[
            if (i > 0) const SizedBox(width: _segmentGap),
            Expanded(
              child: Container(
                height: sceneSegmentsHeight,
                decoration: BoxDecoration(
                  color: i <= index
                      ? color
                      : color.withValues(alpha: _waitingOpacity),
                  borderRadius: BorderRadius.circular(sceneSegmentsHeight / 2),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
