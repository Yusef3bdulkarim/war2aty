import 'package:flutter_test/flutter_test.dart';
import 'package:war2aty/core/error/app_failure.dart';
import 'package:war2aty/core/papers/usecases/delete_all_papers.dart';
import 'package:war2aty/core/reminders/usecases/delete_all_reminders.dart';
import 'package:war2aty/core/result/result.dart';
import 'package:war2aty/core/settings/usecases/delete_all_app_data.dart';

import '../../../support/fakes.dart';

// F11-T11: settings' «حذف كل بيانات التطبيق» — composes the narrower
// delete-all actions.
void main() {
  late FakePapersRepository papersRepository;
  late FakeRemindersRepository remindersRepository;
  late FakeReminderScheduler scheduler;
  late FakeAppSettingsRepository settingsRepository;
  late DeleteAllAppData useCase;

  setUp(() {
    papersRepository = FakePapersRepository();
    remindersRepository = FakeRemindersRepository();
    scheduler = FakeReminderScheduler();
    settingsRepository = FakeAppSettingsRepository();
    useCase = DeleteAllAppData(
      DeleteAllPapers(papersRepository),
      DeleteAllReminders(remindersRepository, scheduler),
      settingsRepository,
    );
  });
  tearDown(() => papersRepository.dispose());

  test('deletes papers, reminders, and settings, in order', () async {
    final result = await useCase();

    expect(result.isOk, isTrue);
    expect(papersRepository.deleteAllCalled, isTrue);
    expect(remindersRepository.deleteAllCalled, isTrue);
    expect(settingsRepository.clearCalled, isTrue);
  });

  test('stops after the papers step fails, without touching reminders or '
      'settings', () async {
    papersRepository.deleteAllOutcome = const Err(LocalDatabaseFailure());

    final result = await useCase();

    expect(result, const Err<void, AppFailure>(LocalDatabaseFailure()));
    expect(remindersRepository.deleteAllCalled, isFalse);
    expect(settingsRepository.clearCalled, isFalse);
  });

  test(
    'stops after the reminders step fails, without clearing settings',
    () async {
      remindersRepository.deleteAllOutcome = const Err(LocalDatabaseFailure());

      final result = await useCase();

      expect(result.isErr, isTrue);
      expect(papersRepository.deleteAllCalled, isTrue);
      expect(settingsRepository.clearCalled, isFalse);
    },
  );

  test('surfaces a settings-clear failure', () async {
    settingsRepository.clearOutcome = const Err(LocalDatabaseFailure());

    final result = await useCase();

    expect(result, const Err<void, AppFailure>(LocalDatabaseFailure()));
  });
}
