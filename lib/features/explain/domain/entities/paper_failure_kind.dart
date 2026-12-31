import '../../../../core/error/app_failure.dart';

enum PaperFailureKind {
  offline,
  limitReached,
  serviceUsedUp,
  serviceProblem;

  static PaperFailureKind fromFailure(AppFailure failure) => switch (failure) {
    NoInternetFailure() => PaperFailureKind.offline,
    DailyLimitReachedFailure() => PaperFailureKind.limitReached,
    GlobalCapacityReachedFailure() => PaperFailureKind.serviceUsedUp,
    _ => PaperFailureKind.serviceProblem,
  };
}
