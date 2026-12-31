import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/audio/reading_speed_cubit.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/navigation/app_route_observer.dart';
import '../../core/papers/usecases/record_paper_reading.dart';
import '../../core/reminders/reminder.dart';
import '../../core/theme/app_colors.dart';
import '../../core/voice/voice_playback_cubit.dart';
import '../../core/widgets/user_activity_scope.dart';
import '../../features/bootstrap/presentation/cubit/app_update_cubit.dart';
import '../../features/capture/domain/entities/capture_source.dart';
import '../../features/capture/domain/entities/captured_photo.dart';
import '../../features/capture/domain/usecases/cleanup_capture_files.dart';
import '../../features/capture/presentation/cubit/camera_capture_cubit.dart';
import '../../features/capture/presentation/cubit/camera_permission_cubit.dart';
import '../../features/capture/presentation/cubit/capture_gate_cubit.dart';
import '../../features/capture/presentation/cubit/capture_gate_state.dart';
import '../../features/capture/presentation/cubit/gallery_picker_cubit.dart';
import '../../features/capture/presentation/cubit/image_preview_cubit.dart';
import '../../features/capture/presentation/screens/camera_capture_screen.dart';
import '../../features/capture/presentation/screens/camera_permission_gate.dart';
import '../../features/capture/presentation/screens/gallery_picker_screen.dart';
import '../../features/capture/presentation/screens/image_preview_screen.dart';
import '../../features/capture/presentation/screens/shared_image_opening_screen.dart';
import '../../features/explain/domain/entities/paper_failure_kind.dart';
import '../../features/explain/domain/services/paper_explain_runner.dart';
import '../../features/explain/presentation/cubit/paper_failure_cubit.dart';
import '../../features/explain/presentation/cubit/paper_waiting_cubit.dart';
import '../../features/explain/presentation/cubit/paper_waiting_state.dart';
import '../../features/explain/presentation/paper_retry_holder.dart';
import '../../features/explain/presentation/screens/paper_failure_screen.dart';
import '../../features/explain/presentation/screens/paper_waiting_screen.dart';
import '../../features/home/presentation/cubit/home_cubit.dart';
import '../../features/home/presentation/screens/home_screen.dart';
import '../../features/intro_video/presentation/cubit/video_player_cubit.dart';
import '../../features/intro_video/presentation/screens/intro_film_screen.dart';
import '../../features/paper/presentation/cubit/paper_screen_cubit.dart';
import '../../features/paper/presentation/cubit/paper_voice_failure_cubit.dart';
import '../../features/paper/presentation/cubit/papers_list_cubit.dart';
import '../../features/paper/presentation/cubit/phone_dialer_cubit.dart';
import '../../features/paper/presentation/models/paper_list_card_view.dart';
import '../../features/paper/presentation/screens/paper_screen.dart';
import '../../features/paper/presentation/screens/papers_list_screen.dart';
import '../../features/paper/presentation/widgets/paper_cards_player.dart';
import '../../features/paper/presentation/widgets/paper_voice_starter.dart';
import '../../features/reminders/presentation/cubit/reminder_details_cubit.dart';
import '../../features/reminders/presentation/cubit/reminder_form_cubit.dart';
import '../../features/reminders/presentation/cubit/reminders_cubit.dart';
import '../../features/reminders/presentation/models/manual_reminder_seed.dart';
import '../../features/reminders/presentation/screens/reminder_details_screen.dart';
import '../../features/reminders/presentation/screens/reminder_form_screen.dart';
import '../../features/reminders/presentation/screens/reminder_success_screen.dart';
import '../../features/reminders/presentation/screens/reminders_list_screen.dart';
import '../../features/settings/presentation/screens/privacy_policy_screen.dart';
import '../../features/settings/presentation/screens/settings_screen.dart';
import '../di/service_locator.dart';
import '../launch_status.dart';
import '../share/shared_image_opener.dart';
import '../shell/scaffold_with_nav_bar.dart';

/// Route path constants.
abstract final class AppRoutes {
  static const String home = '/home';
  static const String saved = '/saved';
  static const String reminders = '/reminders';
  static const String settings = '/settings';
  static const String settingsPrivacyPolicy = '/settings/privacy-policy';
  static const String capture = '/capture';
  static const String preview = '/preview';
  static const String howTo = '/how-to';
  static const String documentDetails = '/documents';
  static const String sharedImage = '/shared-image';
  static const String paperFailure = '/paper-failure';
  static const String paperWaiting = '/paper-waiting';
  static const String paper = '/paper';
  static const String reminderManual = '/reminders/manual';
  static const String reminderSuccess = '/reminders/success';

  /// One saved document's details (F08-T08), by its id.
  static String documentDetailsWith(String id) => '$documentDetails/$id';

  /// One reminder's details (F09-T12), by its id.
  static String reminderDetailsWith(String id) => '$reminders/$id';

  /// The capture route for [source].
  ///
  /// The choice rides in the query string rather than in `extra`, so the
  /// location stays a plain restorable path — `extra` is dropped when the OS
  /// kills and restores the app mid-scan.
  static String captureWith(CaptureSource source) =>
      '$capture?source=${source.name}';

  static String paperFailureWith(
    PaperFailureKind kind, {
    CaptureSource? source,
    bool shared = false,
  }) => Uri(
    path: paperFailure,
    queryParameters: {
      'kind': kind.name,
      if (source != null) 'source': source.name,
      if (shared) _sharedParameter: '1',
    },
  ).toString();

  static String paperWith(String id, {bool fresh = false}) => Uri(
    path: '$paper/$id',
    queryParameters: {if (fresh) 'fresh': '1'},
  ).toString();

  /// The crop/rotate preview for the acquired image at [imagePath].
  ///
  /// The path rides in the query string for the same reason [captureWith] does
  /// — a plain restorable location rather than a dropped `extra`.
  static String previewWith(String imagePath, {bool shared = false}) =>
      '$preview?path=${Uri.encodeQueryComponent(imagePath)}'
      '${shared ? '&$_sharedParameter=1' : ''}';

  static const String _sharedParameter = 'shared';

  static bool _isShared(GoRouterState state) =>
      state.uri.queryParameters[_sharedParameter] == '1';
}

/// Builds the app's [GoRouter] around a persistent 4-destination bottom-nav
/// shell.
///
/// [launchStatus] hears from the first screen the app opens on once it has its
/// content, so the launch screen lifts on a whole Home rather than a half-drawn
/// one (F28-T07).
GoRouter createAppRouter({LaunchStatus? launchStatus}) {
  return GoRouter(
    initialLocation: AppRoutes.home,
    // Lets a screen notice it has been popped back onto (see
    // `appRouteObserver`'s doc) — used by the camera and gallery capture
    // screens to re-arm themselves instead of showing a stale, already
    // hand-off-consumed state.
    observers: [appRouteObserver],
    routes: [
      // Deliberately outside the shell: scanning is a task the user finishes
      // and leaves, not a place to browse, so it takes the whole screen and
      // the bottom bar goes away for its duration.
      GoRoute(
        path: AppRoutes.capture,
        builder: (context, state) => _captureEntry(
          context,
          CaptureSource.parse(state.uri.queryParameters['source']),
        ),
      ),
      GoRoute(
        path: AppRoutes.paperFailure,
        builder: (context, state) {
          final kindName = state.uri.queryParameters['kind'];
          final kind = PaperFailureKind.values.asNameMap()[kindName];
          if (kind == null) return const _BackToHome();

          final sourceName = state.uri.queryParameters['source'];
          final source = CaptureSource.values.asNameMap()[sourceName];
          final shared = AppRoutes._isShared(state);

          return BlocProvider<PaperFailureCubit>(
            create: (_) => getIt<PaperFailureCubit>(param1: kind),
            child: Builder(
              builder: (scopeContext) {
                final cubit = scopeContext.read<PaperFailureCubit>();
                return UserActivityScope(
                  onActivity: cubit.userActed,
                  onHidden: cubit.appHidden,
                  onShown: cubit.appShown,
                  child: PaperFailureScreen(
                    kind: kind,
                    onRetry: shared
                        ? getIt<SharedImageOpener>().retryHeldPhoto
                        : () => _handleFailureRetry(context, source),
                    onHome: shared
                        ? getIt<SharedImageOpener>().leave
                        : () => _handleFailureHome(context),
                  ),
                );
              },
            ),
          );
        },
      ),
      // Pushed on top of the capture route: retake pops back to the camera or
      // picker; confirm leaves the flow. Full-screen, outside the shell.
      GoRoute(
        path: AppRoutes.sharedImage,
        pageBuilder: (context, state) => NoTransitionPage(
          key: state.pageKey,
          child: const _BackToSender(child: SharedImageOpeningScreen()),
        ),
      ),
      GoRoute(
        path: AppRoutes.preview,
        pageBuilder: (context, state) {
          final path = state.uri.queryParameters['path'] ?? '';
          final page = BlocProvider<ImagePreviewCubit>(
            create: (_) => getIt<ImagePreviewCubit>(param1: path),
            child: ImagePreviewScreen(
              imagePath: path,
              onConfirmed: (photo) {
                getIt<PaperRetryHolder>().photo = photo;
                context.pushReplacement(AppRoutes.paperWaiting, extra: photo);
              },
              onRetake: context.pop,
            ),
          );
          return AppRoutes._isShared(state)
              ? NoTransitionPage(
                  key: state.pageKey,
                  child: _BackToSender(child: page),
                )
              : MaterialPage(key: state.pageKey, child: page);
        },
      ),
      GoRoute(
        path: AppRoutes.paperWaiting,
        builder: (context, state) {
          final photo = state.extra as CapturedPhoto?;
          return PopScope(
            canPop: false,
            onPopInvokedWithResult: (_, _) =>
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (context.mounted) context.go(AppRoutes.home);
                }),
            child: BlocProvider<PaperWaitingCubit>(
              create: (_) => getIt<PaperWaitingCubit>(param1: photo),
              child: Builder(
                builder: (context) =>
                    BlocListener<PaperWaitingCubit, PaperWaitingState>(
                      listener: (context, waitingState) {
                        switch (waitingState) {
                          case PaperWaitingNavigateToPaper(:final paperId):
                            getIt<PaperRetryHolder>().clear();
                            context.pushReplacement(
                              AppRoutes.paperWith(paperId, fresh: true),
                            );
                          case PaperWaitingFailed(:final kind):
                            context.pushReplacement(
                              AppRoutes.paperFailureWith(kind),
                            );
                            if (kind == PaperFailureKind.serviceProblem) {
                              unawaited(
                                context
                                    .read<AppUpdateCubit>()
                                    .askServerThenCheck(),
                              );
                            }
                          case PaperWaitingInProgress():
                            break;
                        }
                      },
                      child: const PaperWaitingScreen(),
                    ),
              ),
            ),
          );
        },
      ),
      GoRoute(
        path: '${AppRoutes.paper}/:id',
        builder: (context, state) {
          final id = state.pathParameters['id'];
          if (id == null) return const _BackToHome();
          final fresh = state.uri.queryParameters['fresh'] == '1';
          return MultiBlocProvider(
            providers: [
              BlocProvider<PaperScreenCubit>(
                create: (_) =>
                    getIt<PaperScreenCubit>(param1: id, param2: fresh)..start(),
              ),
              BlocProvider<PhoneDialerCubit>(
                create: (_) => getIt<PhoneDialerCubit>(),
              ),
              _paperVoiceProvider(),
              BlocProvider<PaperVoiceFailureCubit>(
                create: (_) => getIt<PaperVoiceFailureCubit>(),
              ),
            ],
            child: PopScope(
              canPop: !fresh,
              onPopInvokedWithResult: (didPop, _) {
                if (didPop) return;
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (context.mounted) context.go(AppRoutes.home);
                });
              },
              child: PaperVoiceStarter(
                fresh: fresh,
                child: PaperScreen(
                  onBack: () => !fresh && context.canPop()
                      ? context.pop()
                      : context.go(AppRoutes.home),
                  onDeleted: fresh ? null : () => context.pop(true),
                  onRemind: (eventDate, eventMinuteOfDay) => context.push(
                    AppRoutes.reminderManual,
                    extra: ManualReminderSeed(
                      eventDate: eventDate,
                      eventMinuteOfDay: eventMinuteOfDay,
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
      // The reminder flow (F09): its own back control, opened from the
      // reminders tab.
      //
      // F09-T04. `instanceName` tells this registration apart from any other
      // on `ReminderFormCubit` (`service_locator.dart`).
      //
      // The `extra` is optional here, unlike every other route in this file
      // that reads one: «إضافة تذكير» in the list header opens an empty form
      // and sends nothing, while F29's quick rows send the date they offered.
      // So a missing — or foreign — `extra` becomes `null` and opens the
      // empty form, rather than bouncing the user to Home.
      GoRoute(
        path: AppRoutes.reminderManual,
        builder: (context, state) {
          final extra = state.extra;
          final seed = extra is ManualReminderSeed ? extra : null;

          return BlocProvider<ReminderFormCubit>(
            create: (_) => getIt<ReminderFormCubit>(
              instanceName: manualReminderFormInstanceName,
              param1: seed,
            ),
            child: ReminderFormScreen(
              screenTitle: context.strings.reminderAddAction,
              onClose: context.pop,
              onSaved: (reminder) => context.pushReplacement(
                AppRoutes.reminderSuccess,
                extra: reminder,
              ),
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.reminderSuccess,
        builder: (context, state) {
          final reminder = state.extra;
          if (reminder is! Reminder) return const _BackToHome();

          return ReminderSuccessScreen(
            reminder: reminder,
            // The reminders tab now exists (F09-T11); "close" still just
            // leaves the flow for Home, matching every other save-confirm
            // screen in the app.
            onViewReminder: () => context.go(AppRoutes.reminders),
            onClose: () => context.go(AppRoutes.home),
          );
        },
      ),
      // One reminder's details (F09-T12): opened from a card in the
      // reminders tab, its own back control like `documentDetails` above.
      GoRoute(
        path: '${AppRoutes.reminders}/:id',
        builder: (context, state) {
          final id = state.pathParameters['id'];
          if (id == null) return const _BackToHome();

          return BlocProvider<ReminderDetailsCubit>(
            create: (_) => getIt<ReminderDetailsCubit>()..start(id),
            child: ReminderDetailsScreen(onClose: context.pop),
          );
        },
      ),
      GoRoute(path: AppRoutes.howTo, pageBuilder: _howToPage),
      // «سياسة الخصوصية» (F11-T12), opened from the settings screen's «عن
      // التطبيق» section — its own back control, like `documentDetails` and
      // `reminderDetails` above.
      GoRoute(
        path: AppRoutes.settingsPrivacyPolicy,
        builder: (context, state) => PrivacyPolicyScreen(onClose: context.pop),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            ScaffoldWithNavBar(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                builder: (context, state) => MultiBlocProvider(
                  providers: [
                    BlocProvider<HomeCubit>(
                      create: (_) => getIt<HomeCubit>()..start(),
                    ),
                    _paperVoiceProvider(),
                    BlocProvider<PaperVoiceFailureCubit>(
                      create: (_) => getIt<PaperVoiceFailureCubit>(),
                    ),
                  ],
                  child: _CaptureGate(
                    builder: (context, capture) =>
                        _homeWithLastPaper(context, capture, launchStatus),
                  ),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.saved,
                builder: (context, state) => MultiBlocProvider(
                  providers: [
                    BlocProvider<PapersListCubit>(
                      create: (_) => getIt<PapersListCubit>()..start(),
                    ),
                    _paperVoiceProvider(),
                    BlocProvider<PaperVoiceFailureCubit>(
                      create: (_) => getIt<PaperVoiceFailureCubit>(),
                    ),
                  ],
                  child: _CaptureGate(
                    builder: (context, capture) => PapersListScreen(
                      onScan: () => capture(CaptureSource.camera),
                      onOpenPaper: (id) async =>
                          await context.push<bool>(AppRoutes.paperWith(id)) ??
                          false,
                    ),
                  ),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.reminders,
                builder: (context, state) => BlocProvider<RemindersCubit>(
                  create: (_) => getIt<RemindersCubit>()..start(),
                  child: RemindersListScreen(
                    onAddReminder: () => context.push(AppRoutes.reminderManual),
                    onOpenReminder: (id) =>
                        context.push(AppRoutes.reminderDetailsWith(id)),
                    // The same route, with the quick row's date and time
                    // riding along as `extra` (F29-T06).
                    onQuickReminder: (seed) =>
                        context.push(AppRoutes.reminderManual, extra: seed),
                    // «صوّر ورقة» on the empty state (F29-T11) — the same
                    // push «مستنداتي»'s own empty state makes, so a reminder
                    // can start from a paper rather than from a blank form.
                    onScan: () => context.push(
                      AppRoutes.captureWith(CaptureSource.camera),
                    ),
                  ),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.settings,
                builder: (context, state) => SettingsScreen(
                  onOpenPrivacyPolicy: () =>
                      context.push(AppRoutes.settingsPrivacyPolicy),
                ),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}

void _handleFailureRetry(BuildContext context, CaptureSource? source) {
  final holder = getIt<PaperRetryHolder>();
  final photo = holder.photo;
  holder.clear();
  if (photo != null) {
    getIt<PaperExplainRunner>().start(photo);
    context.go(AppRoutes.paperWaiting);
  } else if (source != null) {
    context.go(AppRoutes.home);
    context.push(AppRoutes.captureWith(source));
  } else {
    context.go(AppRoutes.home);
  }
}

Widget _homeWithLastPaper(
  BuildContext context,
  ValueChanged<CaptureSource> capture,
  LaunchStatus? launchStatus,
) {
  return PaperCardsPlayer(
    onScreenChanged: (isOnScreen) {
      if (isOnScreen) context.read<HomeCubit>().shown();
    },
    onOpenPaper: (id) => context.push(AppRoutes.paperWith(id)),
    onReadFinished: (id, outcome) =>
        getIt<RecordPaperReading>()(id: id, outcome: outcome),
    builder: (context, player) => HomeScreen(
      onContentLoaded: launchStatus?.markFirstScreenReady,
      cameraTileKey: launchStatus?.cameraTileKey,
      onScan: () {
        player.stopVoice();
        capture(CaptureSource.camera);
      },
      onPickImage: () {
        player.stopVoice();
        capture(CaptureSource.gallery);
      },
      onHowTo: () {
        player.stopVoice();
        context.push(AppRoutes.howTo);
      },
      lastPaperBuilder: (context, paper, now) => player.buildCard(
        paper,
        PaperListCardView.onHome(paper, context.strings, now: now),
      ),
    ),
  );
}

Page<void> _howToPage(BuildContext context, GoRouterState state) =>
    CustomTransitionPage(
      key: state.pageKey,
      opaque: false,
      barrierColor: AppColors.light.ink.withValues(alpha: 0.72),
      transitionDuration: const Duration(milliseconds: 220),
      reverseTransitionDuration: const Duration(milliseconds: 180),
      transitionsBuilder: (context, animation, _, child) => FadeTransition(
        opacity: animation,
        child: MediaQuery.disableAnimationsOf(context)
            ? child
            : ScaleTransition(
                scale: Tween<double>(begin: 0.95, end: 1).animate(
                  CurvedAnimation(parent: animation, curve: Curves.easeOut),
                ),
                child: child,
              ),
      ),
      child: BlocProvider<VideoPlayerCubit>(
        create: (_) => getIt<VideoPlayerCubit>(),
        child: IntroFilmScreen(onEnded: context.pop),
      ),
    );

BlocProvider<VoicePlaybackCubit> _paperVoiceProvider() =>
    BlocProvider<VoicePlaybackCubit>(
      create: (context) =>
          getIt<VoicePlaybackCubit>()
            ..setSpeed(context.read<ReadingSpeedCubit>().state),
    );

class _BackToSender extends StatelessWidget {
  const _BackToSender({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) getIt<SharedImageOpener>().returnToSender();
      },
      child: child,
    );
  }
}

class _CaptureGate extends StatelessWidget {
  const _CaptureGate({required this.builder});

  final Widget Function(
    BuildContext context,
    ValueChanged<CaptureSource> capture,
  )
  builder;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<CaptureGateCubit>(
      create: (_) => getIt<CaptureGateCubit>(),
      child: BlocListener<CaptureGateCubit, CaptureGateState>(
        listenWhen: (_, current) => current is! CaptureGateIdle,
        listener: (context, state) => switch (state) {
          CaptureGateOpen(:final source) => context.push(
            AppRoutes.captureWith(source),
          ),
          CaptureGateOffline(:final source) => context.push(
            AppRoutes.paperFailureWith(
              PaperFailureKind.offline,
              source: source,
            ),
          ),
          CaptureGateServiceOff(:final source) => context.push(
            AppRoutes.paperFailureWith(
              PaperFailureKind.serviceProblem,
              source: source,
            ),
          ),
          CaptureGateIdle() => null,
        },
        child: Builder(
          builder: (context) =>
              builder(context, context.read<CaptureGateCubit>().check),
        ),
      ),
    );
  }
}

void _handleFailureHome(BuildContext context) {
  final holder = getIt<PaperRetryHolder>();
  final photo = holder.photo;
  holder.clear();
  if (photo != null) {
    unawaited(getIt<CleanupCaptureFiles>()([photo.path]));
  }
  context.go(AppRoutes.home);
}

/// The entry point of the capture flow, for the source the user chose.
///
/// The camera goes through the permission gate first; the gallery does not
/// need one — the system photo picker asks for nothing (F03-T03).
Widget _captureEntry(BuildContext context, CaptureSource source) {
  return switch (source) {
    CaptureSource.camera => BlocProvider<CameraPermissionCubit>(
      create: (_) => getIt<CameraPermissionCubit>(),
      child: CameraPermissionGate(
        granted: _cameraViewfinder,
        onDismiss: context.pop,
      ),
    ),
    CaptureSource.gallery => _galleryPicker(context),
  };
}

/// The camera viewfinder, once permission is granted.
///
/// A fresh [CameraCaptureCubit] per entry owns one camera session and releases
/// it when this route is popped. The captured photo hand-off is a placeholder
/// until F03-T06 builds the review screen — for now it returns to Home.
Widget _cameraViewfinder(BuildContext context) {
  return BlocProvider<CameraCaptureCubit>(
    create: (_) => getIt<CameraCaptureCubit>(),
    child: CameraCaptureScreen(
      onCaptured: (photo) => context.push(AppRoutes.previewWith(photo.path)),
      onClose: context.pop,
      // Replaces the camera rather than stacking on it, as the permission
      // sheet's "pick instead" does: the user chose the photos *instead*, so
      // Back from the picker returns Home, not to a camera left open (F24).
      onPickFromPhone: () =>
          context.pushReplacement(AppRoutes.captureWith(CaptureSource.gallery)),
    ),
  );
}

/// The system photo picker flow.
///
/// The chosen photo hand-off is a placeholder until F03-T06 builds the review
/// screen — for now both a pick and a cancel return to Home.
Widget _galleryPicker(BuildContext context) {
  return BlocProvider<GalleryPickerCubit>(
    create: (_) => getIt<GalleryPickerCubit>(),
    child: GalleryPickerScreen(
      onPicked: (photo) => context.push(AppRoutes.previewWith(photo.path)),
      onCancelled: context.pop,
    ),
  );
}

/// Sends the user back to Home, one frame after this builds.
///
/// The scan routes carry their subject with them, and reaching one without it
/// means the flow was restored or deep-linked into halfway through. There is
/// nothing to show, so the route bounces instead of rendering an empty screen.
class _BackToHome extends StatelessWidget {
  const _BackToHome();

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.mounted) context.go(AppRoutes.home);
    });
    return const SizedBox.shrink();
  }
}
