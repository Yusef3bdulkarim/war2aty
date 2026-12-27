import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../capture_palette.dart';

const _spinnerAppearance = Duration(milliseconds: 1000);
const _afterAWhile = Interval(0.7, 1);

class SharedImageOpeningScreen extends StatelessWidget {
  const SharedImageOpeningScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: previewBackground,
        body: Center(
          child: Semantics(
            liveRegion: true,
            label: context.strings.previewProcessing,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: _spinnerAppearance,
              curve: _afterAWhile,
              builder: (_, opacity, spinner) =>
                  Opacity(opacity: opacity, child: spinner),
              child: CircularProgressIndicator(
                color: AppColors.of(context).onBrand,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
