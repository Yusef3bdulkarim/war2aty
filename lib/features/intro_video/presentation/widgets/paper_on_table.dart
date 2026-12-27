import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

const String letterAsset = 'assets/images/intro_video/letter.webp';
const String tableAsset = 'assets/images/intro_video/table.webp';

const double _letterAspectRatio = 1240 / 1754;
const double _letterWidthFactor = 0.8;
const double _letterTilt = -0.035;

class PaperOnTable extends StatelessWidget {
  const PaperOnTable({super.key});

  static Future<void> precache(BuildContext context) => Future.wait([
    precacheImage(const AssetImage(letterAsset), context),
    precacheImage(const AssetImage(tableAsset), context),
  ]);

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(tableAsset, fit: BoxFit.cover, excludeFromSemantics: true),
        Center(
          child: Transform.rotate(
            angle: _letterTilt,
            child: FractionallySizedBox(
              widthFactor: _letterWidthFactor,
              child: AspectRatio(
                aspectRatio: _letterAspectRatio,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.of(context).ink.withValues(alpha: 0.5),
                        offset: const Offset(0, 6),
                        blurRadius: 18,
                      ),
                    ],
                  ),
                  child: Image.asset(
                    letterAsset,
                    fit: BoxFit.fill,
                    excludeFromSemantics: true,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
