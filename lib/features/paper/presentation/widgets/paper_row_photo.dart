import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/icons/stroke_icon.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../cubit/paper_photo_cubit.dart';
import '../cubit/paper_photo_state.dart';

const double _width = 44;
const double _height = 56;

class PaperRowPhoto extends StatelessWidget {
  const PaperRowPhoto({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final placeholder = Center(
      child: StrokeIcon(
        StrokeGlyph.paperExplanationSheet,
        color: colors.iconInfo,
        size: 22,
      ),
    );

    return ExcludeSemantics(
      child: Container(
        width: _width,
        height: _height,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: BorderRadius.circular(AppRadii.xs),
        ),
        foregroundDecoration: BoxDecoration(
          border: Border.all(color: colors.borderCool),
          borderRadius: BorderRadius.circular(AppRadii.xs),
        ),
        child: BlocBuilder<PaperPhotoCubit, PaperPhotoState>(
          builder: (context, state) => switch (state) {
            PaperPhotoMissing() => placeholder,
            PaperPhotoReady(:final bytes) => Image.memory(
              bytes,
              fit: BoxFit.cover,
              cacheHeight: (_height * MediaQuery.devicePixelRatioOf(context))
                  .round(),
              errorBuilder: (_, _, _) => placeholder,
            ),
          },
        ),
      ),
    );
  }
}
