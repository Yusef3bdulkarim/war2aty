sealed class AppUpdateState {
  const AppUpdateState();
}

final class AppUpdateUnknown extends AppUpdateState {
  const AppUpdateUnknown();
}

final class AppUpToDate extends AppUpdateState {
  const AppUpToDate();
}

final class AppUpdateRequired extends AppUpdateState {
  const AppUpdateRequired();
}
