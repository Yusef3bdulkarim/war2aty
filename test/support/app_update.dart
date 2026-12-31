import 'package:war2aty/core/app_update/minimum_app_version_store.dart';
import 'package:war2aty/core/app_update/usecases/is_update_required.dart';
import 'package:war2aty/core/env/app_environment.dart';
import 'package:war2aty/core/env/usecases/get_app_version.dart';
import 'package:war2aty/core/usage/usage_repository.dart';
import 'package:war2aty/core/usage/usecases/sync_daily_usage.dart';
import 'package:war2aty/core/voice/usecases/remind_with_fixed_line.dart';
import 'package:war2aty/features/bootstrap/presentation/cubit/app_update_cubit.dart';

import 'fakes.dart';
import 'voice_fakes.dart';

AppUpdateCubit appUpdateCubit({
  required UsageRepository usage,
  MinimumAppVersionStore? minimumVersion,
  FakeFixedLinePlayer? player,
}) => AppUpdateCubit(
  isUpdateRequired: IsUpdateRequired(
    minimumVersion ?? FakeMinimumAppVersionStore(),
    GetAppVersion(AppEnvironment.dev(isAndroid: true, appVersion: '1.1.0')),
  ),
  syncDailyUsage: SyncDailyUsage(usage),
  speaker: RemindWithFixedLine(speakerThrough(player ?? FakeFixedLinePlayer())),
);
