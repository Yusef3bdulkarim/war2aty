import '../../error/app_failure.dart';
import '../../papers/usecases/delete_all_papers.dart';
import '../../reminders/usecases/delete_all_reminders.dart';
import '../../result/result.dart';
import '../app_settings_repository.dart';

/// Wipes everything «حذف كل بيانات التطبيق» promises (F11-T11): every
/// paper, every reminder, and every setting/usage-cache row.
///
/// Composes the narrower delete-all actions rather than talking to
/// [PapersRepository]/[RemindersRepository]/`ReminderScheduler` directly,
/// so each cascade/reconcile rule stays defined in exactly one place. Stops
/// at the first failure — pressing on regardless could leave the user with
/// "your data was wiped" feedback next to data that, in fact, wasn't.
///
/// Never touches secure storage — see [AppSettingsRepository].
final class DeleteAllAppData {
  const DeleteAllAppData(
    this._deleteAllPapers,
    this._deleteAllReminders,
    this._settingsRepository,
  );

  final DeleteAllPapers _deleteAllPapers;
  final DeleteAllReminders _deleteAllReminders;
  final AppSettingsRepository _settingsRepository;

  Future<Result<void, AppFailure>> call() async {
    final papers = await _deleteAllPapers();
    if (papers.isErr) return papers;
    final reminders = await _deleteAllReminders();
    if (reminders.isErr) return reminders;
    return _settingsRepository.clearAllSettingsAndUsageCache();
  }
}
