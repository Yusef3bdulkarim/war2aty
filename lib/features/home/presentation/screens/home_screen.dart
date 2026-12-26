import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../cubit/home_cubit.dart';
import '../cubit/home_state.dart';
import '../widgets/capture_controls.dart';
import '../widgets/intro_video_circle.dart';

const double _pageSide = 20;
const double _pageTop = 12;
const double _navBarClearance = 96;
const double _controlsMargin = 40;
const double _titleFontSize = 20;

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    required this.onScan,
    required this.onPickImage,
    this.onContentLoaded,
    super.key,
  });

  final VoidCallback onScan;
  final VoidCallback onPickImage;
  final VoidCallback? onContentLoaded;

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
          child: CustomScrollView(
            slivers: [
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    _pageSide,
                    _pageTop,
                    _pageSide,
                    _navBarClearance,
                  ),
                  child: Column(
                    children: [
                      const _Header(),
                      const Spacer(),
                      const SizedBox(height: _controlsMargin),
                      BlocSelector<HomeCubit, HomeState, bool>(
                        selector: (state) => state.invitesFirstPaper,
                        builder: (context, isPulsing) => CaptureControls(
                          isPulsing: isPulsing,
                          onScan: onScan,
                          onPickImage: onPickImage,
                        ),
                      ),
                      const SizedBox(height: _controlsMargin),
                      const Expanded(child: _LastPapersLine()),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              context.strings.homeGreetingTitle,
              style: AppTypography.headlineLarge.copyWith(
                fontSize: _titleFontSize,
                height: 1.4,
                color: AppColors.of(context).ink,
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        const IntroVideoCircle(),
      ],
    );
  }
}

class _LastPapersLine extends StatelessWidget {
  const _LastPapersLine();

  @override
  Widget build(BuildContext context) {
    return BlocSelector<HomeCubit, HomeState, int?>(
      selector: (state) => state.lastPapersLeft,
      builder: (context, left) => left == null
          ? const SizedBox.shrink()
          : Align(
              alignment: Alignment.topCenter,
              child: Text(
                context.strings.homeLastPapersLeft(left),
                textAlign: TextAlign.center,
                style: AppTypography.labelLarge.copyWith(
                  color: AppColors.of(context).textSecondary,
                ),
              ),
            ),
    );
  }
}
