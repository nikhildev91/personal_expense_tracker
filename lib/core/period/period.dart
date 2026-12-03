enum InsightRange { week, month, year }

const monthLabels = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

const weekdayLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

class DatePeriod {
  DatePeriod({required this.start, required this.end});

  final DateTime start;
  final DateTime end;

  bool containsIso(String iso) {
    final startIso = isoDate(start);
    final endIso = isoDate(end);
    return iso.compareTo(startIso) >= 0 && iso.compareTo(endIso) <= 0;
  }
}

DateTime dateOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);

int normalizeMonthStart(int day) => day.clamp(1, 28).toInt();

String isoDate(DateTime value) {
  final date = dateOnly(value);
  final year = date.year.toString().padLeft(4, '0');
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}

String isoNow([DateTime? clock]) {
  final now = clock ?? DateTime.now();
  final hour = now.hour.toString().padLeft(2, '0');
  final minute = now.minute.toString().padLeft(2, '0');
  final second = now.second.toString().padLeft(2, '0');
  return '${isoDate(now)}T$hour:$minute:$second';
}

DateTime parseIsoDate(String value) {
  final parts = value.split('-');
  return DateTime(
    int.parse(parts[0]),
    int.parse(parts[1]),
    int.parse(parts[2]),
  );
}

DatePeriod monthPeriodContaining(DateTime day, int monthStartDay) {
  final startDay = normalizeMonthStart(monthStartDay);
  final date = dateOnly(day);
  final start = date.day >= startDay
      ? DateTime(date.year, date.month, startDay)
      : DateTime(date.year, date.month - 1, startDay);
  final nextStart = DateTime(start.year, start.month + 1, startDay);
  final end = nextStart.subtract(const Duration(days: 1));
  return DatePeriod(start: start, end: end);
}

DatePeriod weekPeriodContaining(DateTime day) {
  final date = dateOnly(day);
  final start = date.subtract(Duration(days: date.weekday - DateTime.monday));
  return DatePeriod(start: start, end: start.add(const Duration(days: 6)));
}

DatePeriod yearPeriodContaining(DateTime day) {
  final date = dateOnly(day);
  return DatePeriod(
    start: DateTime(date.year, 1, 1),
    end: DateTime(date.year, 12, 31),
  );
}

DatePeriod monthByOffset(DateTime today, int monthStartDay, int offset) {
  final base = monthPeriodContaining(today, monthStartDay);
  final anchor = DateTime(
    base.start.year,
    base.start.month + offset,
    base.start.day,
  );
  return monthPeriodContaining(anchor, monthStartDay);
}

DatePeriod insightPeriod(
  DateTime today,
  int monthStartDay,
  InsightRange range,
  int offset,
) {
  switch (range) {
    case InsightRange.week:
      final base = weekPeriodContaining(today);
      return weekPeriodContaining(base.start.add(Duration(days: 7 * offset)));
    case InsightRange.month:
      return monthByOffset(today, monthStartDay, offset);
    case InsightRange.year:
      return yearPeriodContaining(DateTime(today.year + offset, 6, 1));
  }
}

String formatPrettyDate(DateTime date) {
  return '${date.day} ${monthLabels[date.month - 1]} ${date.year}';
}

String formatMonthTitle(DatePeriod period, int monthStartDay) {
  final sameMonth =
      period.start.year == period.end.year &&
      period.start.month == period.end.month;
  if (normalizeMonthStart(monthStartDay) == 1 && sameMonth) {
    return '${monthLabels[period.start.month - 1]} ${period.start.year}';
  }
  return '${formatPrettyDate(period.start)} – ${formatPrettyDate(period.end)}';
}

String formatPeriodLabel(
  DatePeriod period,
  InsightRange range,
  int monthStartDay,
) {
  switch (range) {
    case InsightRange.week:
      return '${formatPrettyDate(period.start)} – ${formatPrettyDate(period.end)}';
    case InsightRange.month:
      return formatMonthTitle(period, monthStartDay);
    case InsightRange.year:
      return '${period.start.year}';
  }
}

String formatDayHeading(String iso, DateTime today) {
  final date = parseIsoDate(iso);
  final current = dateOnly(today);
  if (date == current) return 'Today';
  if (date == current.subtract(const Duration(days: 1))) return 'Yesterday';
  return formatPrettyDate(date);
}

String greetingFor(DateTime now) {
  if (now.hour < 12) return 'Good morning';
  if (now.hour < 17) return 'Good afternoon';
  return 'Good evening';
}
