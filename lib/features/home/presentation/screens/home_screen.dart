import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/papers/saved_paper.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../cubit/home_cubit.dart';
import '../cubit/home_state.dart';
import '../widgets/gallery_row.dart';
import '../widgets/how_to_button.dart';
import '../widgets/how_to_card.dart';
import '../widgets/photo_card.dart';

const double _pageSide = 20;
const double _pageTop = 6;
const double _headerMinHeight = 44;
const double _headerGapBelow = 14;
const double _cardGap = 12;
const double _navBarClearance = 108;

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    required this.onScan,
    required this.onPickImage,
    required this.onHowTo,
    required this.lastPaperBuilder,
    this.onContentLoaded,
    this.cameraTileKey,
    super.key,
  });

  final VoidCallback onScan;
  final VoidCallback onPickImage;
  final VoidCallback onHowTo;
  final Widget Function(BuildContext context, SavedPaper paper, DateTime now)
  lastPaperBuilder;
  final VoidCallback? onContentLoaded;
  final Key? cameraTileKey;

  @override
  Widget build(BuildContext context) {
    return BlocListener<HomeCubit, HomeState>(
      listenWhen: (previous, current) =>
          !previous.hasLoaded && current.hasLoaded,
      listener: (_, _) => onContentLoaded?.call(),
      child: Scaffold(
        backgroundColor: AppColors.of(context).surface,
        body: SafeArea(
          bottom: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              _pageSide,
              _pageTop,
              _pageSide,
              _navBarClearance,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Header(onHowTo: onHowTo),
                const SizedBox(height: _headerGapBelow),
                BlocSelector<HomeCubit, HomeState, int?>(
                  selector: (state) => state.lastPapersLeft,
                  builder: (context, left) => PhotoCard(
                    onPressed: onScan,
                    lastPapersLeft: left,
                    cameraTileKey: cameraTileKey,
                  ),
                ),
                const SizedBox(height: _cardGap),
                GalleryRow(onPressed: onPickImage),
                BlocSelector<HomeCubit, HomeState, LastPaperSection>(
                  selector: (state) => state.lastPaper,
                  builder: (context, lastPaper) => switch (lastPaper) {
                    NoPapersYet() => _BelowGallery(
                      HowToCard(onPressed: onHowTo),
                    ),
                    LastPaperReady(:final paper, :final now) => _BelowGallery(
                      lastPaperBuilder(context, paper, now),
                    ),
                    LastPaperLoading() ||
                    LastPaperUnavailable() => const SizedBox.shrink(),
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BelowGallery extends StatelessWidget {
  const _BelowGallery(this.child);

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: _cardGap),
    child: child,
  );
}

class _Header extends StatelessWidget {
  const _Header({required this.onHowTo});

  final VoidCallback onHowTo;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: _headerMinHeight),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        runAlignment: WrapAlignment.center,
        runSpacing: 6,
        children: [
          Semantics(
            header: true,
            child: Text(
              context.strings.homeTitle,
              style: AppTypography.headlineLarge.copyWith(
                color: AppColors.of(context).ink,
              ),
            ),
          ),
          BlocSelector<HomeCubit, HomeState, bool>(
            selector: (state) => switch (state.lastPaper) {
              LastPaperReady() || LastPaperUnavailable() => true,
              LastPaperLoading() || NoPapersYet() => false,
            },
            builder: (context, isShown) => isShown
                ? HowToButton(onPressed: onHowTo)
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}
