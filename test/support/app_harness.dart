/// Boots the whole app for an end-to-end journey test (F27-T17).
///
/// Everything in this file exists to make one thing possible: driving the
/// shipped app — the real `configureDependencies` graph, the real router, the
/// real Drift database, the real Dio client with its real interceptors, the
/// real repositories, mappers, validators and schedulers — from a tap on Home
/// to a row in the database, and to assert on what came out at the far end.
///
/// What is faked is only where the app meets something outside itself:
///
/// - **the platform**: camera, photo picker, the `image` package's
///   rotate/crop/downscale work, the notifications plugin, TTS, permissions,
///   connectivity, secure storage, the session directory, the encrypted
///   paper image store, the voice edges (speech tokens, model,
///   PCM sink, audio store, players — through [VoicePlaybackRig]), the system
///   TTS settings channel and the external link launcher;
/// - **the network**: one [FakeEdgeFunctions] HTTP adapter under the app's own
///   Dio, so `get-usage` and `explain-document` answer with real wire JSON —
///   including the `fixtures/explain_invoice.json` fixture — and every request
///   the app sent can be read back and asserted on.
///
/// Nothing between those two edges is replaced. That is the point: a journey
/// test that stubbed `ExplainRepository` would prove the screens talk to each
/// other, and nothing about the DTOs, the failure mapping, the quota cache or
/// the notification the user actually gets.
///
/// ## Two things a caller has to know
///
/// 1. **The identity is the real stub, not Supabase.** The harness runs a
///    *configured* dev environment so DI picks the real Edge Function
///    datasources, then registers [StubAuthRepository] over it — the same
///    class an unconfigured build uses. `Supabase.initialize` is a process
///    global that `bootstrap` owns, and a test must not call it.
/// 2. **The explain run needs the real clock.** It reads the photo off disk
///    and base64-encodes it in `Isolate.run` (`DefaultExplainRepository`), and
///    neither completes inside `testWidgets`'s `FakeAsync` zone. Use
///    [AppHarness.settleExplainRun] after any step that starts it, or the
///    journey hangs on the waiting screen.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:war2aty/app/app.dart';
import 'package:war2aty/app/di/service_locator.dart';
import 'package:war2aty/core/app_update/minimum_app_version_store.dart';
import 'package:war2aty/core/connectivity/connectivity_service.dart';
import 'package:war2aty/core/database/app_database.dart';
import 'package:war2aty/core/env/app_environment.dart';
import 'package:war2aty/core/error/app_failure.dart';
import 'package:war2aty/core/papers/paper_image_store.dart';
import 'package:war2aty/core/permissions/permission_service.dart';
import 'package:war2aty/core/platform/external_link_service.dart';
import 'package:war2aty/core/platform/system_tts_settings.dart';
import 'package:war2aty/core/reminders/local_notifications_port.dart';
import 'package:war2aty/core/result/result.dart';
import 'package:war2aty/core/storage/analysis_session.dart';
import 'package:war2aty/core/storage/analysis_session_storage.dart';
import 'package:war2aty/core/storage/secure_storage_service.dart';
import 'package:war2aty/core/time/cairo_day.dart';
import 'package:war2aty/core/usage/usage_remote_data_source.dart';
import 'package:war2aty/core/voice/encrypted_audio_store.dart';
import 'package:war2aty/core/voice/fixed_line_player.dart';
import 'package:war2aty/core/voice/voice_playback_cubit.dart';
import 'package:war2aty/features/audio_reader/domain/services/text_to_speech_service.dart';
import 'package:war2aty/features/bootstrap/data/repositories/stub_auth_repository.dart';
import 'package:war2aty/features/bootstrap/domain/repositories/auth_repository.dart';
import 'package:war2aty/features/bootstrap/domain/services/legacy_document_files_purge.dart';
import 'package:war2aty/features/capture/domain/entities/captured_photo.dart';
import 'package:war2aty/features/capture/domain/services/capture_file_cleanup.dart';
import 'package:war2aty/features/capture/domain/services/image_cropper.dart';
import 'package:war2aty/features/capture/domain/services/image_downscaler.dart';
import 'package:war2aty/features/capture/domain/services/image_picker_service.dart';
import 'package:war2aty/features/capture/domain/services/image_rotator.dart';
import 'package:war2aty/features/capture/domain/services/shared_image_service.dart';
import 'package:war2aty/features/capture/domain/usecases/capture_photo.dart';
import 'package:war2aty/features/capture/domain/usecases/dispose_camera.dart';
import 'package:war2aty/features/capture/domain/usecases/focus_camera.dart';
import 'package:war2aty/features/capture/domain/usecases/initialize_camera.dart';
import 'package:war2aty/features/capture/domain/usecases/set_camera_flash.dart';
import 'package:war2aty/features/capture/presentation/cubit/camera_capture_cubit.dart';
import 'package:war2aty/features/explain/data/datasources/edge_function_explain_remote_data_source.dart';
import 'package:war2aty/features/explain/domain/services/paper_explain_runner.dart';
import 'package:war2aty/features/intro_video/domain/services/film_sound_player.dart';
import 'package:war2aty/features/intro_video/domain/services/screen_wake.dart';
import 'package:war2aty/features/voice/domain/services/speech_script_source.dart';
import 'package:war2aty/features/voice/domain/services/speech_synthesizer.dart';

import '../features/intro_video/intro_video_fakes.dart';
import 'fakes.dart';
import 'pump_app.dart';
import 'voice_fakes.dart';
import 'voice_playback_rig.dart';

/// The hour the journey's deadline carries, so the reminder form opens with
/// its default alert already in place (a date with no time has none, and the
/// save button stays disabled until the user adds one — that path is
/// `reminder_form_*`'s to cover, not this one's).
const String kJourneyDeadlineTime = '10:00';

/// How far ahead the journey's deadline sits.
///
/// Relative to today rather than fixed, because the scheduler only schedules
/// alerts still in the future and the fixture's own 2024 deadline is long
/// past. A week is wide enough that no run can land on the wrong side of it.
const Duration kJourneyDeadlineLeadTime = Duration(days: 7);

/// One call the app made to an Edge Function.
final class EdgeCall {
  EdgeCall(this.path, this.body, this.headers);

  /// Path relative to the functions base URL, e.g. `/analyze-document`.
  final String path;

  /// The decoded request body, or `null` for a GET.
  final Map<String, dynamic>? body;

  /// The headers the request actually left with — so a test can see that the
  /// real interceptors ran (`apikey`, `Authorization`, `x-request-id`).
  final Map<String, Object?> headers;
}

/// What a fake Edge Function answers with: a status and a body, or a
/// transport failure that never reaches one.
final class EdgeReply {
  const EdgeReply.json(this.statusCode, this.body) : transportFailure = null;

  /// The call fails below HTTP — a timeout, a dead socket. [statusCode] and
  /// [body] are never used.
  const EdgeReply.transportFailure(DioExceptionType this.transportFailure)
    : statusCode = 0,
      body = null;

  /// A §31 error envelope.
  factory EdgeReply.error(
    int statusCode,
    String code, {
    Map<String, Object?>? details,
  }) => EdgeReply.json(statusCode, {
    'error': {'code': code, 'message': 'test', 'details': ?details},
  });

  final int statusCode;
  final Object? body;
  final DioExceptionType? transportFailure;
}

/// The app's whole backend, as one Dio adapter.
///
/// Installed on the app's own `Dio` — so the request that arrives here has
/// been through `RequestIdInterceptor`, `ApiLogInterceptor` and
/// `AuthInterceptor` exactly as it would on a phone, and the response goes
/// back up through the real datasource, repository, validator and mapper.
///
/// Each endpoint has a default answer that makes the happy path work; a test
/// overrides only the one it is about, with [reply] (every call) or
/// [replyOnce] (this call, then back to the default).
final class FakeEdgeFunctions implements HttpClientAdapter {
  FakeEdgeFunctions({
    this.dailyLimit = 3,
    this.usedToday = 0,
    this.analysisEnabled = true,
    this.explainEnabled = true,
    this.minimumAppVersion = '1.0.0',
    Map<String, Object?>? explainBody,
  }) : explainBody = explainBody ?? journeyExplainBody();

  /// The quota this backend is holding, which `get-usage` reports and a
  /// successful `explain-document` consumes a slot of — as the server does,
  /// so the count Home shows afterwards is the one the journey earned.
  int dailyLimit;
  int usedToday;
  bool analysisEnabled;
  bool explainEnabled;
  String minimumAppVersion;

  /// The explain-document success body. Defaults to the bundled invoice
  /// fixture with a reminder-worthy deadline (see [journeyExplainBody]).
  Map<String, Object?> explainBody;

  /// Every call the app made, in order.
  final List<EdgeCall> calls = [];

  /// Paths asked for that this backend does not serve. A journey that reached
  /// an endpoint nobody expected should fail loudly rather than read as a
  /// service error.
  final List<String> unexpectedPaths = [];

  final Map<String, EdgeReply> _overrides = {};
  final Map<String, List<EdgeReply>> _queues = {};

  /// Answers every call to [path] with [reply], until told otherwise.
  void reply(String path, EdgeReply reply) => _overrides[path] = reply;

  /// Answers the next call to [path] with this reply, then falls back to
  /// whatever [reply] installed, or to the default. Call it more than once to
  /// queue a sequence.
  void replyOnce(String path, EdgeReply reply) =>
      (_queues[path] ??= []).add(reply);

  int get remainingToday => (dailyLimit - usedToday).clamp(0, dailyLimit);

  /// Every call to [path], in order.
  Iterable<EdgeCall> callsTo(String path) =>
      calls.where((call) => call.path == path);

  /// How many times [path] was called.
  int countOf(String path) => callsTo(path).length;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final path = options.path;
    calls.add(EdgeCall(path, _decodeBody(options.data), {...options.headers}));

    final reply = _queues[path]?.isNotEmpty ?? false
        ? _queues[path]!.removeAt(0)
        : _overrides[path] ?? _defaultFor(path);

    if (reply.transportFailure case final failure?) {
      throw DioException(requestOptions: options, type: failure);
    }

    // The server reserves and consumes the user's slot; the app only mirrors
    // it. Only a success consumes one — a refused or failed analysis does not
    // (§31 rule 6, and the result screen's «المحاولة دي مش محسوبة»).
    if (path == kExplainDocumentPath && _isSuccess(reply.statusCode)) {
      usedToday++;
    }

    return ResponseBody.fromString(
      jsonEncode(reply.body),
      reply.statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}

  EdgeReply _defaultFor(String path) {
    switch (path) {
      case kGetUsagePath:
        return EdgeReply.json(200, usageBody());
      case kExplainDocumentPath:
        return EdgeReply.json(200, explainBody);
      default:
        unexpectedPaths.add(path);
        return EdgeReply.error(500, 'INTERNAL_ERROR');
    }
  }

  /// Today's quota in `get-usage`'s wire shape (API_CONTRACT §32).
  Map<String, Object?> usageBody() {
    final today = cairoDateOf(DateTime.now());
    return {
      'schema_version': '1.0',
      'usage_date':
          '${today.year.toString().padLeft(4, '0')}-'
          '${today.month.toString().padLeft(2, '0')}-'
          '${today.day.toString().padLeft(2, '0')}',
      'daily_limit': dailyLimit,
      'used_today': usedToday,
      'remaining_today': remainingToday,
      'resets_at': nextCairoResetAfter(DateTime.now()).toIso8601String(),
      'analysis_enabled': analysisEnabled,
      'explain_enabled': explainEnabled,
      'minimum_app_version': minimumAppVersion,
    };
  }

  static bool _isSuccess(int status) => status >= 200 && status < 300;

  static Map<String, dynamic>? _decodeBody(Object? data) {
    if (data is Map<String, dynamic>) return data;
    if (data is String) {
      final decoded = jsonDecode(data);
      return decoded is Map<String, dynamic> ? decoded : null;
    }
    return null;
  }
}

/// The `fixtures/explain_invoice.json` fixture — a real explain-document success
/// body — with its deadline moved to [kJourneyDeadlineLeadTime] from today and
/// given a time.
///
/// Read off disk synchronously on purpose: real file I/O inside a
/// `testWidgets` body never completes (see `flutter_test_config.dart`), and
/// this is the one place the journey needs the shipped fixture rather than a
/// JSON literal written to match it.
Map<String, Object?> journeyExplainBody({DateTime? deadline}) {
  final raw = File(
    'test/support/fixtures/explain_invoice.json',
  ).readAsStringSync();
  final body = jsonDecode(raw) as Map<String, dynamic>;
  final at = deadline ?? journeyDeadline();

  body['date'] = {
    ...(body['date'] as Map<String, dynamic>),
    'date':
        '${at.year.toString().padLeft(4, '0')}-'
        '${at.month.toString().padLeft(2, '0')}-'
        '${at.day.toString().padLeft(2, '0')}',
    'time': kJourneyDeadlineTime,
  };
  return body;
}

/// The day the journey's paper is due: a week out, at date granularity.
DateTime journeyDeadline() {
  final now = DateTime.now().add(kJourneyDeadlineLeadTime);
  return DateTime(now.year, now.month, now.day);
}

/// An [AnalysisSessionStorage] that creates a session on real disk.
///
/// The online route reads the confirmed photo's bytes, so the file has to
/// exist; the offline route never opens it. Every directory created is deleted
/// again when the test ends.
final class TempAnalysisSessionStorage implements AnalysisSessionStorage {
  TempAnalysisSessionStorage(this._root);

  final Directory _root;

  /// The id of every session created, in order.
  final List<String> created = [];

  @override
  Future<Result<AnalysisSession, AppFailure>> createSession(
    CapturedPhoto photo,
  ) async {
    final id = 'journey-session-${created.length + 1}';
    created.add(id);
    final directory = Directory('${_root.path}/analysis_sessions/$id')
      ..createSync(recursive: true);
    final processed = File('${directory.path}/processed.jpg')
      ..writeAsBytesSync(File(photo.path).readAsBytesSync());
    return Ok(AnalysisSession(id: id, imagePath: processed.path));
  }

  @override
  Future<void> deleteSession(String sessionId) async {
    final directory = Directory('${_root.path}/analysis_sessions/$sessionId');
    if (directory.existsSync()) directory.deleteSync(recursive: true);
  }

  @override
  Future<Result<int, AppFailure>> deleteStaleSessions() async => const Ok(0);

  /// Whether the session directory for [sessionId] is still on disk.
  bool hasSession(String sessionId) =>
      Directory('${_root.path}/analysis_sessions/$sessionId').existsSync();
}

/// The booted app, with every fake the journey can drive or assert on.
final class AppHarness {
  AppHarness({
    required this.tester,
    required this.backend,
    required this.camera,
    required this.picker,
    required this.permissions,
    required this.connectivity,
    required this.notifications,
    required this.tts,
    required this.paperImages,
    required this.cleanup,
    required this.fixedLines,
    required this.voice,
    required this.sessions,
    required this.database,
    required this.photoPath,
    required this.sharedImages,
    required this.deadline,
  });

  final WidgetTester tester;
  final FakeEdgeFunctions backend;
  final FakeCameraService camera;
  final FakeImagePickerService picker;
  final FakePermissionService permissions;
  final FakeConnectivityService connectivity;
  final FakeLocalNotificationsPort notifications;
  final FakeTextToSpeechService tts;
  final FakePaperImageStore paperImages;
  final FakeCaptureFileCleanup cleanup;
  final FakeSharedImageService sharedImages;
  final FakeFixedLinePlayer fixedLines;
  final VoicePlaybackRig voice;
  final TempAnalysisSessionStorage sessions;
  final AppDatabase database;

  /// The real file the fake camera hands back as its photo.
  final String photoPath;

  /// The deadline the journey's paper carries, resolved **once** when the app
  /// was booted. A test asserts against this rather than recomputing it: two
  /// `DateTime.now()` calls either side of local midnight would disagree, and
  /// the test would fail for the date rather than for the app.
  final DateTime deadline;

  GoRouter get router => getIt<GoRouter>();

  /// The saved papers currently in the database.
  ///
  /// A one-shot select, not the DAO's `watch…` stream: Drift delivers a
  /// stream's first value through `Timer.run`, and a timer inside a
  /// `testWidgets` body only fires when a pump advances the clock — so
  /// awaiting the stream here would hang the test rather than read the row.
  Future<List<ReminderRow>> savedReminders() =>
      database.select(database.reminders).get();

  Future<List<PaperRow>> savedPapers() =>
      database.select(database.papers).get();

  /// Every alert row, for asserting what a saved reminder scheduled.
  Future<List<ReminderAlertRow>> savedAlerts() =>
      database.select(database.reminderAlerts).get();

  /// Where the app is right now, as a path.
  String get location => router.state.uri.toString();

  bool get explainRunning => getIt<PaperExplainRunner>().isRunning;

  Future<void> settleFrames({int rounds = 12}) async {
    for (var round = 0; round < rounds; round++) {
      await tester.pump(const Duration(milliseconds: 100));
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    }
  }

  Future<void> settleExplainRun({int maxRounds = 60}) async {
    for (var round = 0; round < maxRounds && explainRunning; round++) {
      await tester.pump(const Duration(milliseconds: 100));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
    }
    expect(explainRunning, isFalse, reason: 'the explain run never finished');
    for (var frame = 0; frame < 6; frame++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// Tears the app down inside the test body, where the clock can still run.
  ///
  /// Closing the app closes its cubits, which cancel their Drift query
  /// streams, and Drift schedules a zero-duration timer to finish that
  /// cancellation. `flutter_test` unmounts the tree itself once the body
  /// returns, but the `pump()` it follows with does not advance the clock, so
  /// that timer is still pending when the binding checks — and every journey
  /// would fail on "a Timer is still pending even after the widget tree was
  /// disposed" rather than on anything it asserted. [journeyTest] calls this;
  /// a test that boots the app by hand has to.
  Future<void> dispose() async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  }
}

/// A journey over a freshly booted app, torn down the way one has to be.
///
/// [boot] defaults to [bootApp]'s own defaults; pass a closure to change them.
void journeyTest(
  String description,
  Future<void> Function(AppHarness harness) body, {
  Future<AppHarness> Function(WidgetTester tester) boot = bootApp,
}) {
  testWidgets(description, (tester) async {
    final harness = await boot(tester);
    await body(harness);
    await harness.dispose();
  });
}

/// Boots the real app over the real dependency graph, with the boundaries
/// above faked, and settles on whatever screen it opens on.
///
Future<AppHarness> bootApp(
  WidgetTester tester, {
  bool connected = true,
  PermissionOutcome permissions = PermissionOutcome.granted,
  int dailyLimit = 3,
  int usedToday = 0,
  bool analysisEnabled = true,
  bool explainEnabled = true,
  bool photoLostWithTheApp = false,
  bool openedByShare = false,
  bool stopsAtFirstFrame = false,
  DateTime? deadline,
  String minimumAppVersion = '1.0.0',
  String? savedMinimumAppVersion,
}) async {
  if (!stopsAtFirstFrame) reduceMotion(tester);

  final temp = Directory.systemTemp.createTempSync('war2aty-journey');
  addTearDown(() {
    // Best effort: on Windows a file the app had open (the session image) can
    // still be held when the test ends, and a failed cleanup must not be
    // reported as the test's failure.
    try {
      if (temp.existsSync()) temp.deleteSync(recursive: true);
    } on FileSystemException {
      // Left for the OS to reap with the rest of the temp directory.
    }
  });

  // A real JPEG-named file for the camera to "take": the online route reads
  // its bytes, and the preview screen points `Image.file` at it.
  final photo = File('${temp.path}/shot.jpg')..writeAsBytesSync(_onePxJpeg);

  final database = memoryDatabase();
  addTearDown(database.close);
  if (savedMinimumAppVersion != null) {
    await DriftMinimumAppVersionStore(database).write(savedMinimumAppVersion);
  }

  // A *configured* dev environment: `isConfigured` is what makes DI choose the
  // real Edge Function datasources and the real usage repository over the
  // refuse-everything stubs. Nothing talks to this host — `FakeEdgeFunctions`
  // is installed below the Dio that would.
  await configureDependencies(
    const AppEnvironment(
      flavor: Flavor.dev,
      supabaseUrl: 'http://127.0.0.1:54321',
      supabaseAnonKey: 'journey-publishable-key',
      appVersion: '1.1.0',
    ),
    database: database,
  );
  addTearDown(getIt.reset);

  // Only from here on: `configureDependencies` itself must still fail on a
  // double registration, which this would otherwise hide. Put back
  // afterwards so it cannot leak into another test in the same file.
  getIt.allowReassignment = true;
  addTearDown(() => getIt.allowReassignment = false);

  final paperDeadline = deadline ?? journeyDeadline();
  final backend = FakeEdgeFunctions(
    dailyLimit: dailyLimit,
    usedToday: usedToday,
    analysisEnabled: analysisEnabled,
    explainEnabled: explainEnabled,
    minimumAppVersion: minimumAppVersion,
    explainBody: journeyExplainBody(deadline: paperDeadline),
  );
  final camera = FakeCameraService(photo: CapturedPhoto(photo.path));
  final picker = FakeImagePickerService(
    photo: CapturedPhoto(photo.path),
    lostPhoto: photoLostWithTheApp ? CapturedPhoto(photo.path) : null,
  );
  final sharedImages = FakeSharedImageService();
  if (openedByShare) sharedImages.hold(CapturedPhoto(photo.path));
  final permissionService = FakePermissionService(outcome: permissions);
  final connectivityService = FakeConnectivityService(connected: connected);
  final notifications = FakeLocalNotificationsPort();
  final tts = FakeTextToSpeechService();
  addTearDown(tts.dispose);
  final paperImages = FakePaperImageStore()..loadResult = _onePxJpeg;
  final sessions = TempAnalysisSessionStorage(temp);
  final cleanup = FakeCaptureFileCleanup();
  final fixedLines = FakeFixedLinePlayer();
  final voice = VoicePlaybackRig();
  addTearDown(() => unawaited(voice.dispose()));

  getIt
    // Identity: the stub, over fake secure storage — never Supabase (see the
    // library doc).
    ..registerLazySingleton<SecureStorageService>(FakeSecureStorage.new)
    ..registerLazySingleton<AuthRepository>(
      () => StubAuthRepository(getIt(), getIt()),
    )
    // Platform channels.
    ..registerLazySingleton<PermissionService>(() => permissionService)
    ..registerLazySingleton<ConnectivityService>(() => connectivityService)
    ..registerLazySingleton<LocalNotificationsPort>(() => notifications)
    ..registerLazySingleton<TextToSpeechService>(() => tts)
    ..registerLazySingleton<ImagePickerService>(() => picker)
    ..registerLazySingleton<SharedImageService>(() => sharedImages)
    ..registerLazySingleton<ImageRotator>(FakeImageRotator.new)
    ..registerLazySingleton<ImageDownscaler>(
      () => FakeImageDownscaler(output: CapturedPhoto(photo.path)),
    )
    ..registerLazySingleton<FixedLinePlayer>(() => fixedLines)
    ..registerFactory<FilmSoundPlayer>(FakeFilmSoundPlayer.new)
    ..registerLazySingleton<ScreenWake>(FakeScreenWake.new)
    ..registerLazySingleton<SystemTtsSettings>(FakeSystemTtsSettings.new)
    ..registerLazySingleton<ExternalLinkService>(FakeExternalLinkService.new)
    ..registerFactory<VoicePlaybackCubit>(() => voice.cubit)
    ..registerLazySingleton<SpeechScriptSource>(FakeSpeechScriptSource.new)
    ..registerLazySingleton<SpeechSynthesizer>(FakeSpeechSynthesizer.new)
    ..registerLazySingleton<ImageCropper>(FakeImageCropper.new)
    // Files: the session directory is real (the online route reads from it),
    // the encrypted store and the temp-file sweep are not.
    ..registerLazySingleton<AnalysisSessionStorage>(() => sessions)
    ..registerLazySingleton<LegacyDocumentFilesPurge>(
      FakeLegacyDocumentFilesPurge.new,
    )
    ..registerLazySingleton<CaptureFileCleanup>(() => cleanup)
    ..registerLazySingleton<PaperImageStore>(() => paperImages)
    ..registerLazySingleton<EncryptedAudioStore>(FakeEncryptedAudioStore.new)
    // The one dependency DI builds inside a cubit factory rather than
    // registering: `PlatformCameraService` is constructed in place, so the
    // only way past it is to re-wire this one cubit exactly as DI does.
    ..registerFactory<CameraCaptureCubit>(
      () => CameraCaptureCubit(
        preview: const FakeCameraPreview(),
        initializeCamera: InitializeCamera(camera),
        capturePhoto: CapturePhoto(camera),
        setCameraFlash: SetCameraFlash(camera),
        focusCamera: FocusCamera(camera),
        disposeCamera: DisposeCamera(camera),
        cleanupFiles: getIt(),
      ),
    );

  // Installed on the app's own client, so the request still goes through
  // every real interceptor on its way here.
  getIt<Dio>().httpClientAdapter = backend;

  await tester.pumpWidget(const WaraqtiApp());
  if (!stopsAtFirstFrame) await tester.pumpAndSettle();

  return AppHarness(
    tester: tester,
    backend: backend,
    camera: camera,
    picker: picker,
    permissions: permissionService,
    connectivity: connectivityService,
    notifications: notifications,
    tts: tts,
    paperImages: paperImages,
    cleanup: cleanup,
    fixedLines: fixedLines,
    voice: voice,
    sessions: sessions,
    database: database,
    photoPath: photo.path,
    sharedImages: sharedImages,
    deadline: paperDeadline,
  );
}

/// The smallest real JPEG: a 1x1 white pixel, as base64.
///
/// The camera's photo has to be a file that exists and is named `.jpg` — the
/// online request reads its bytes and derives `image/jpeg` from the extension
/// — but nothing in the app decodes it (the quality and rotate services are
/// faked), so one pixel is enough.
final Uint8List _onePxJpeg = base64Decode(
  '/9j/4AAQSkZJRgABAQAAAQABAAD/2wBDAAgGBgcGBQgHBwcJCQgKDBQNDAsLDBkS'
  'Ew8UHRofHh0aHBwgJC4nICIsIxwcKDcpLDAxNDQ0Hyc5PTgyPC4zNDL/wAALCAAB'
  'AAEBAREA/8QAHwAAAQUBAQEBAQEAAAAAAAAAAAECAwQFBgcICQoL/8QAtRAAAgED'
  'AwIEAwUFBAQAAAF9AQIDAAQRBRIhMUEGE1FhByJxFDKBkaEII0KxwRVS0fAkM2Jy'
  'ggkKFhcYGRolJicoKSo0NTY3ODk6Q0RFRkdISUpTVFVWV1hZWmNkZWZnaGlqc3R1'
  'dnd4eXqDhIWGh4iJipKTlJWWl5iZmqKjpKWmp6ipqrKztLW2t7i5usLDxMXGx8jJ'
  'ytLT1NXW19jZ2uHi4+Tl5ufo6erx8vP09fb3+Pn6/9oACAEBAAA/ANLPIP/Z',
);
