import '../../env/app_environment.dart';
import '../../env/usecases/get_app_version.dart';
import '../app_version.dart';
import '../minimum_app_version_store.dart';

final class IsUpdateRequired {
  const IsUpdateRequired(this._store, this._getAppVersion);

  final MinimumAppVersionStore _store;
  final GetAppVersion _getAppVersion;

  Future<bool> call() async {
    final saved = (await _store.read()).valueOrNull;
    final minimum = saved == null ? null : AppVersion.tryParse(saved);
    final installed = _installedVersion();
    if (minimum == null || installed == null) return false;
    return installed.compareTo(minimum) < 0;
  }

  AppVersion? _installedVersion() {
    final version = _getAppVersion();
    final couldNotBeRead = version == AppEnvironment.fallbackAppVersion;
    return couldNotBeRead ? null : AppVersion.tryParse(version);
  }
}
