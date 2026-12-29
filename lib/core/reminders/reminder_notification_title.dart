import '../localization/app_strings.dart';
import '../time/cairo_day.dart';
import 'reminder.dart';

/// Builds the notification title for the alert of [reminder] that fires at
/// [firesAt]: how close the event is, then «عندك تذكير» and the reminder's own
/// title — «فاضل 3 أيام: عندك تذكير فاتورة الكهرباء». The stage is worked out
/// from [firesAt], not from the clock, so the same alert always gets the same
/// words however many times reconcile reschedules it.
///
/// The title is all a notification says: the user's note stays off the lock
/// screen for everyone (F49).
String reminderNotificationTitle(
  Reminder reminder,
  AppStrings strings, {
  required DateTime firesAt,
}) => _titleOf(
  _stageOf(reminder, firesAt),
  strings.reminderNotificationHiddenTitleOf(reminder.title),
  strings,
);

String _titleOf(_Stage stage, String title, AppStrings s) => switch (stage) {
  _DaysAway(:final days) => s.reminderNotificationTitleDaysLeft(
    s.reminderNotificationDays(days),
    title,
  ),
  _Tomorrow() => s.reminderNotificationTitleTomorrow(title),
  _HoursAway(:final hours) => s.reminderNotificationTitleIn(
    s.reminderNotificationHours(hours),
    title,
  ),
  _MinutesAway(:final minutes) => s.reminderNotificationTitleIn(
    s.reminderNotificationMinutes(minutes),
    title,
  ),
  _Today() => s.reminderNotificationTitleToday(title),
  _Now() => s.reminderNotificationTitleNow(title),
};

/// How far [firesAt] is from [reminder]'s event: whole Cairo calendar days
/// first, then — on the event's own day, when it has a time — hours or
/// minutes.
_Stage _stageOf(Reminder reminder, DateTime firesAt) {
  // DST-aware ([cairoWallClockOf], not [cairoDateOf]): an alert at 23:30
  // Cairo summer time is still on that day, not the next.
  final firesWallClock = cairoWallClockOf(firesAt);
  final firesDay = DateTime.utc(
    firesWallClock.year,
    firesWallClock.month,
    firesWallClock.day,
  );
  // As printed on the paper, no timezone conversion (`Reminder.eventDate`).
  final eventDay = DateTime.utc(
    reminder.eventDate.year,
    reminder.eventDate.month,
    reminder.eventDate.day,
  );
  final daysAway = eventDay.difference(firesDay).inDays;

  if (daysAway >= 2) return _DaysAway(daysAway);
  if (daysAway == 1) return const _Tomorrow();
  // An alert after the event's day only happens once a missed reminder is
  // snoozed — it is due, the same as one firing on time.
  if (daysAway < 0) return const _Now();

  final eventInstant = reminder.eventInstant;
  if (eventInstant == null) return const _Today();

  final minutes = eventInstant.difference(firesAt).inMinutes;
  if (minutes <= 0) return const _Now();
  if (minutes < 60) return _MinutesAway(minutes);
  return _HoursAway((minutes / 60).round());
}

sealed class _Stage {
  const _Stage();
}

final class _DaysAway extends _Stage {
  const _DaysAway(this.days);
  final int days;
}

final class _Tomorrow extends _Stage {
  const _Tomorrow();
}

final class _HoursAway extends _Stage {
  const _HoursAway(this.hours);
  final int hours;
}

final class _MinutesAway extends _Stage {
  const _MinutesAway(this.minutes);
  final int minutes;
}

final class _Today extends _Stage {
  const _Today();
}

final class _Now extends _Stage {
  const _Now();
}
