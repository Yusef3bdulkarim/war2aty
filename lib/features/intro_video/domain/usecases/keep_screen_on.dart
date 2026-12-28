import '../services/screen_wake.dart';

final class KeepScreenOn {
  const KeepScreenOn(this._screen);

  final ScreenWake _screen;

  Future<bool> call({required bool isOn}) => _screen.keepOn(isOn: isOn);
}
