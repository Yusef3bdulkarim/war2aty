import 'package:flutter/material.dart';

import '../widgets/paper_on_table.dart';

const double _closestScale = 1.75;
const Alignment _closeUpPoint = Alignment(0, -0.12);

class PaperScene extends StatelessWidget {
  const PaperScene({required this.progress, super.key});

  final Animation<double> progress;

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: ScaleTransition(
        alignment: _closeUpPoint,
        scale: progress
            .drive(CurveTween(curve: Curves.easeInOut))
            .drive(Tween(begin: 1, end: _closestScale)),
        child: const RepaintBoundary(child: PaperOnTable()),
      ),
    );
  }
}
