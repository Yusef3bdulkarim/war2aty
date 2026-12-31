import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/icons/stroke_icon.dart';
import '../../../../core/legal/legal_links.dart';
import '../../../../core/legal/presentation/legal_links_cubit.dart';
import '../../../../core/legal/presentation/legal_links_state.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../cubit/app_update_cubit.dart';
import 'launch_screen.dart';

const Duration _arrival = Duration(milliseconds: 650);
const double _markSize = 132;
const double _markTopShare = 0.16;
const double _side = 24;
const double _buttonHeight = 58;
const double _hearAgainHeight = 52;

class UpdateRequiredScreen extends StatefulWidget {
  const UpdateRequiredScreen({super.key});

  @override
  State<UpdateRequiredScreen> createState() => _UpdateRequiredScreenState();
}

class _UpdateRequiredScreenState extends State<UpdateRequiredScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _arrival,
  );
  late final CurvedAnimation _markMove = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0, 0.65, curve: Curves.easeInOut),
  );
  late final CurvedAnimation _wordsFade = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.65, 1),
  );
  late final AppUpdateCubit _update = context.read<AppUpdateCubit>();

  @override
  void initState() {
    super.initState();
    _update.sayUpdateIsNeeded();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller.isCompleted) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    unawaited(_update.stopSpeaking());
    _markMove.dispose();
    _wordsFade.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _openStore() {
    unawaited(_update.stopSpeaking());
    unawaited(context.read<LegalLinksCubit>().open(LegalLink.storePage));
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    final colors = AppColors.of(context);
    final screenHeight = MediaQuery.sizeOf(context).height;
    final markTop = screenHeight * _markTopShare;
    final markDrop =
        screenHeight / 2 -
        (MediaQuery.paddingOf(context).top + markTop + _markSize / 2);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: BlocListener<LegalLinksCubit, LegalLinksState>(
        listener: (context, state) {
          if (state != const LegalLinkUnavailable(LegalLink.storePage)) return;
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(content: Text(strings.updateStoreOpenFailed)),
            );
        },
        child: Scaffold(
          backgroundColor: kLaunchBackground,
          body: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(_side, markTop, _side, 16),
                    child: Column(
                      children: [
                        AnimatedBuilder(
                          animation: _markMove,
                          builder: (context, child) => Transform.translate(
                            offset: Offset(0, markDrop * (1 - _markMove.value)),
                            child: Transform.scale(
                              scale: lerpDouble(
                                kSplashMarkSize / _markSize,
                                1,
                                _markMove.value,
                              ),
                              child: child,
                            ),
                          ),
                          child: Image.asset(
                            kBrandMarkAsset,
                            width: _markSize,
                            height: _markSize,
                            excludeFromSemantics: true,
                          ),
                        ),
                        const SizedBox(height: 36),
                        FadeTransition(
                          opacity: _wordsFade,
                          child: Column(
                            children: [
                              Semantics(
                                header: true,
                                child: Text(
                                  strings.updateRequiredTitle,
                                  textAlign: TextAlign.center,
                                  style: AppTypography.headlineLarge.copyWith(
                                    color: colors.onBrand,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                strings.updateRequiredMessage,
                                textAlign: TextAlign.center,
                                style: AppTypography.bodyMedium.copyWith(
                                  fontSize: 17,
                                  height: 1.8,
                                  color: colors.onBrand,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                FadeTransition(
                  opacity: _wordsFade,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(_side, 8, _side, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        FilledButton(
                          onPressed: _openStore,
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(_buttonHeight),
                            backgroundColor: colors.card,
                            foregroundColor: colors.brandDeep,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            textStyle: AppTypography.labelLarge.copyWith(
                              fontSize: 18,
                              fontWeight: AppTypography.extraBold,
                            ),
                          ),
                          child: Text(
                            strings.updateRequiredAction,
                            textAlign: TextAlign.center,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextButton.icon(
                          onPressed: _update.sayUpdateIsNeeded,
                          style: TextButton.styleFrom(
                            minimumSize: const Size.fromHeight(
                              _hearAgainHeight,
                            ),
                            foregroundColor: colors.onBrand,
                            textStyle: AppTypography.labelLarge.copyWith(
                              fontWeight: AppTypography.bold,
                            ),
                          ),
                          icon: StrokeIcon(
                            StrokeGlyph.speaker,
                            size: 21,
                            color: colors.onBrand,
                          ),
                          label: Text(strings.updateRequiredHearAgain),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
