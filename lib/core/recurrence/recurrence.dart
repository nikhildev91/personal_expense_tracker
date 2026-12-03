import '../period/period.dart';

enum RecurrenceFrequency { weekly, monthly }

RecurrenceFrequency frequencyFromName(String name) {
  return name == RecurrenceFrequency.weekly.name
      ? RecurrenceFrequency.weekly
      : RecurrenceFrequency.monthly;
}

DateTime addMonthsClamped(DateTime from, int months, int preferredDay) {
  final base = DateTime(from.year, from.month + months, 1);
  final lastDay = DateTime(base.year, base.month + 1, 0).day;
  final day = preferredDay.clamp(1, lastDay).toInt();
  return DateTime(base.year, base.month, day);
}

DateTime nextOccurrence({
  required DateTime from,
  required RecurrenceFrequency frequency,
  int? dayOfMonth,
  int? weekday,
}) {
  final date = dateOnly(from);
  switch (frequency) {
    case RecurrenceFrequency.weekly:
      return date.add(const Duration(days: 7));
    case RecurrenceFrequency.monthly:
      final preferred = dayOfMonth ?? date.day;
      return addMonthsClamped(date, 1, preferred);
  }
}

DateTime upcomingWeekday(
  DateTime from,
  int weekday, {
  bool includeToday = true,
}) {
  final date = dateOnly(from);
  var delta = weekday - date.weekday;
  if (delta < 0) delta += 7;
  if (delta == 0 && !includeToday) delta = 7;
  return date.add(Duration(days: delta));
}

DateTime initialWeeklyDate(DateTime today, int weekday) {
  return upcomingWeekday(today, weekday);
}

DateTime initialMonthlyDate(DateTime today, int dayOfMonth) {
  final current = dateOnly(today);
  var candidate = addMonthsClamped(
    DateTime(current.year, current.month, 1),
    0,
    dayOfMonth,
  );
  if (candidate.isBefore(current)) {
    candidate = addMonthsClamped(candidate, 1, dayOfMonth);
  }
  return candidate;
}

DateTime rollForward({
  required DateTime next,
  required DateTime today,
  required RecurrenceFrequency frequency,
  int? dayOfMonth,
  int? weekday,
}) {
  var cursor = dateOnly(next);
  final limit = dateOnly(today);
  var guard = 0;
  while (cursor.isBefore(limit) && guard < 500) {
    cursor = nextOccurrence(
      from: cursor,
      frequency: frequency,
      dayOfMonth: dayOfMonth,
      weekday: weekday,
    );
    guard++;
  }
  return cursor;
}

class CatchUpPlan {
  const CatchUpPlan({required this.dates, required this.nextDate});

  final List<DateTime> dates;
  final DateTime nextDate;
}

CatchUpPlan planCatchUp({
  required DateTime nextDate,
  required DateTime today,
  required RecurrenceFrequency frequency,
  int? dayOfMonth,
  int? weekday,
  int maxItems = 36,
}) {
  final todayDate = dateOnly(today);
  var cursor = dateOnly(nextDate);
  final dates = <DateTime>[];
  while (!cursor.isAfter(todayDate) && dates.length < maxItems) {
    dates.add(cursor);
    cursor = nextOccurrence(
      from: cursor,
      frequency: frequency,
      dayOfMonth: dayOfMonth,
      weekday: weekday,
    );
  }
  if (!cursor.isAfter(todayDate)) {
    cursor = rollForward(
      next: cursor,
      today: todayDate,
      frequency: frequency,
      dayOfMonth: dayOfMonth,
      weekday: weekday,
    );
  }
  return CatchUpPlan(dates: dates, nextDate: cursor);
}
