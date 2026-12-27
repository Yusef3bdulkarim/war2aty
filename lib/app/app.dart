import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../core/accessibility/high_contrast_cubit.dart';
import '../core/accessibility/text_size.dart';
import '../core/accessibility/text_size_cubit.dart';
import '../core/audio/reading_speed_cubit.dart';
import '../core/legal/presentation/legal_links_cubit.dart';
import '../core/localization/app_localizations.dart';
import '../core/localization/locale_cubit.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_theme.dart';
import '../features/bootstrap/presentation/cubit/bootstrap_cubit.dart';
import '../features/bootstrap/presentation/cubit/bootstrap_state.dart';
import '../features/bootstrap/presentation/screens/launch_screen.dart';
import '../features/bootstrap/presentation/widgets/launch_hand_off.dart';
import '../features/settings/presentation/cubit/settings_cubit.dart';
import 'di/service_locator.dart';
import 'launch_status.dart';
import 'notifications/reminder_notification_opener.dart';
import 'notifications/reminder_notification_taps.dart';
import 'share/shared_image_opener.dart';

/// Root widget.
///
/// The app launches into [LaunchScreen], which shows the launch frame while the
/// ordered init sequence runs and offers a retry if a critical step fails. Once
/// launch succeeds the router shell replaces it. Text direction follows the
/// active locale automatically (Arabic → RTL, English → LTR).
///
/// The app is built *under* the opaque launch screen and only revealed once it
/// has its content, which [LaunchHandOff] then fades off it — never a cut from
/// one to the other.
class WaraqtiApp extends StatelessWidget {
  const WaraqtiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<LocaleCubit>(create: (_) => getIt<LocaleCubit>()..load()),
        BlocProvider<TextSizeCubit>(
          create: (_) => getIt<TextSizeCubit>()..load(),
        ),
        BlocProvider<HighContrastCubit>(
          create: (_) => getIt<HighContrastCubit>()..load(),
        ),
        BlocProvider<ReadingSpeedCubit>(
          create: (_) => getIt<ReadingSpeedCubit>()..load(),
        ),
        BlocProvider<BootstrapCubit>(
          create: (_) => getIt<BootstrapCubit>()..start(),
        ),
        // Eagerly loaded so every setting is already resolved by the time the
        // user reaches the Settings tab — previously created only on first tab
        // visit, causing a visible skeleton/delay split against the three
        // cubits above (which were always root-scoped). Now all six sections
        // appear together, no skeleton needed on normal hardware.
        BlocProvider<SettingsCubit>(
          create: (_) => getIt<SettingsCubit>()..load(),
        ),
        // F27-T20. App-scoped for the same reason `SettingsCubit` is, but the
        // other way round: it holds nothing to load, and the two screens that
        // use it sit in different branches of the tree — the settings «عن
        // التطبيق» rows inside the shell, and «سياسة الخصوصية» as a top-level
        // route outside it. One provider here beats one on each route.
        BlocProvider<LegalLinksCubit>(create: (_) => getIt<LegalLinksCubit>()),
      ],
      child: BlocBuilder<LocaleCubit, Locale>(
        builder: (context, locale) {
          return BlocBuilder<TextSizeCubit, TextSize>(
            builder: (context, textSize) {
              return BlocBuilder<HighContrastCubit, bool>(
                builder: (context, highContrast) {
                  return BlocConsumer<BootstrapCubit, BootstrapState>(
                    listenWhen: (previous, current) =>
                        previous is! BootstrapSuccess &&
                        current is BootstrapSuccess,
                    listener: (_, _) =>
                        WidgetsBinding.instance.addPostFrameCallback(
                          (_) => getIt<SharedImageOpener>().start(),
                        ),
                    // Only the launch/ready switch matters here, not every
                    // stage tick.
                    buildWhen: (previous, current) =>
                        (previous is BootstrapSuccess) !=
                        (current is BootstrapSuccess),
                    builder: (context, bootstrapState) {
                      return LaunchHandOff(
                        isContentReady: () =>
                            getIt<LaunchStatus>().opensSharedImage
                            ? getIt<SharedImageOpener>().hasShownArrival
                            : getIt<LaunchStatus>().firstScreenReady,
                        landingTile: () =>
                            getIt<ReminderNotificationTaps>().hasPending ||
                                getIt<LaunchStatus>().hasRecoveredPhoto ||
                                getIt<LaunchStatus>().opensSharedImage
                            ? null
                            : getIt<LaunchStatus>().cameraTileOnScreen,
                        onRevealed: () {
                          // Order matters: a notification tap that launched
                          // the app opens as soon as the launch screen is
                          // gone, before the housekeeping it no longer waits
                          // for.
                          getIt<LaunchStatus>().markHandedOff();
                          context.read<BootstrapCubit>().finishLaunch();
                        },
                        app: bootstrapState is BootstrapSuccess
                            ? MaterialApp.router(
                                onGenerateTitle: (context) =>
                                    context.strings.appName,
                                debugShowCheckedModeBanner: false,
                                theme: highContrast
                                    ? AppTheme.highContrast()
                                    : AppTheme.light(),
                                locale: locale,
                                supportedLocales:
                                    AppLocalizations.supportedLocales,
                                localizationsDelegates:
                                    AppLocalizations.delegates,
                                localeResolutionCallback:
                                    AppLocalizations.resolve,
                                routerConfig: getIt<GoRouter>(),
                                builder: _withNotificationOpener(
                                  _appBuilder(textSize, highContrast),
                                ),
                              )
                            : null,
                        launchScreen: MaterialApp(
                          onGenerateTitle: (context) => context.strings.appName,
                          debugShowCheckedModeBanner: false,
                          theme: highContrast
                              ? AppTheme.highContrast()
                              : AppTheme.light(),
                          locale: locale,
                          supportedLocales: AppLocalizations.supportedLocales,
                          localizationsDelegates: AppLocalizations.delegates,
                          localeResolutionCallback: AppLocalizations.resolve,
                          home: const LaunchScreen(),
                          builder: _appBuilder(textSize, highContrast),
                        ),
                      );
                    },
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}

/// Wraps [builder] so a reminder notification tap opens that reminder
/// (F25-T04) — only on the router's app, the one that can navigate.
///
TransitionBuilder _withNotificationOpener(TransitionBuilder builder) =>
    (context, child) => ReminderNotificationOpener(
      taps: getIt<ReminderNotificationTaps>(),
      router: getIt<GoRouter>(),
      revealed: getIt<LaunchStatus>().handedOff,
      child: builder(context, child),
    );

/// Returns the [MaterialApp.builder] that applies the user's [TextSize]
/// (F11-T05) and active [AppColors] palette (F11-T06).
///
/// The scaler is [resolveTextScaler]'s: the larger of the OS's text size and
/// the user's choice, capped at [kMaxTextScale]. [TextSize.normal] still goes
/// through it, because "normal" means "don't add anything of our own", not
/// "ignore the phone's accessibility settings" — which is what this builder
/// used to do (F27-T15). [AppColorsScope]
/// is installed here too, above every route, so [AppColors.of] resolves
/// [highContrast] anywhere in the tree — the same reach [MediaQuery] already
/// has.
TransitionBuilder _appBuilder(TextSize textSize, bool highContrast) {
  final colors = highContrast ? AppColors.highContrast : AppColors.light;
  return (context, child) {
    // Dark status-bar icons by default: almost every screen is the light
    // surface. A screen on a dark or teal surface asks for light ones with
    // its own region — the result hero, the camera, the photo preview (F21).
    // Without this default, Flutter would keep whichever style the last such
    // screen asked for, leaving white icons on the light screens after it.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: AppColorsScope(
        colors: colors,
        child: MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: resolveTextScaler(
              MediaQuery.textScalerOf(context),
              textSize,
            ),
          ),
          child: child!,
        ),
      ),
    );
  };
}
