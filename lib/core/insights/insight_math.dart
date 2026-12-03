import '../period/period.dart';

class MoneyBucket {
  const MoneyBucket({
    required this.label,
    required this.incomeMinor,
    required this.expenseMinor,
  });

  final String label;
  final int incomeMinor;
  final int expenseMinor;
}

class CategorySpend {
  const CategorySpend({
    required this.name,
    required this.colorValue,
    required this.amountMinor,
  });

  final String name;
  final int colorValue;
  final int amountMinor;
}

class InsightEntry {
  const InsightEntry({
    required this.occurredOn,
    required this.kind,
    required this.amountMinor,
    required this.categoryName,
    required this.colorValue,
  });

  final String occurredOn;
  final String kind;
  final int amountMinor;
  final String categoryName;
  final int colorValue;
}

List<MoneyBucket> buildBuckets({
  required InsightRange range,
  required DatePeriod period,
  required List<InsightEntry> entries,
}) {
  switch (range) {
    case InsightRange.week:
      return _days(period, entries);
    case InsightRange.month:
      return _chunks(period, entries);
    case InsightRange.year:
      return _months(period, entries);
  }
}

List<CategorySpend> expenseSlices(List<InsightEntry> entries, {int limit = 6}) {
  final totals = <String, CategorySpend>{};
  for (final entry in entries) {
    if (entry.kind != 'expense') continue;
    final current = totals[entry.categoryName];
    totals[entry.categoryName] = CategorySpend(
      name: entry.categoryName,
      colorValue: entry.colorValue,
      amountMinor: (current?.amountMinor ?? 0) + entry.amountMinor,
    );
  }
  final ranked = totals.values.toList()
    ..sort((a, b) => b.amountMinor.compareTo(a.amountMinor));
  if (ranked.length <= limit) return ranked;
  final head = ranked.take(limit - 1).toList();
  final rest = ranked.skip(limit - 1).fold<int>(0, (sum, item) {
    return sum + item.amountMinor;
  });
  head.add(
    CategorySpend(name: 'Other', colorValue: 0xFF6E7781, amountMinor: rest),
  );
  return head;
}

List<MoneyBucket> _days(DatePeriod period, List<InsightEntry> entries) {
  return [
    for (var index = 0; index < 7; index++)
      _bucket(
        label:
            weekdayLabels[period.start.add(Duration(days: index)).weekday - 1],
        start: period.start.add(Duration(days: index)),
        end: period.start.add(Duration(days: index)),
        entries: entries,
      ),
  ];
}

List<MoneyBucket> _chunks(DatePeriod period, List<InsightEntry> entries) {
  final buckets = <MoneyBucket>[];
  var cursor = dateOnly(period.start);
  final last = dateOnly(period.end);
  while (!cursor.isAfter(last)) {
    final tentative = cursor.add(const Duration(days: 6));
    final end = tentative.isAfter(last) ? last : tentative;
    final label = cursor.day == end.day
        ? '${cursor.day}'
        : '${cursor.day}–${end.day}';
    buckets.add(
      _bucket(label: label, start: cursor, end: end, entries: entries),
    );
    cursor = end.add(const Duration(days: 1));
  }
  return buckets;
}

List<MoneyBucket> _months(DatePeriod period, List<InsightEntry> entries) {
  return [
    for (var month = 1; month <= 12; month++)
      _bucket(
        label: monthLabels[month - 1],
        start: DateTime(period.start.year, month, 1),
        end: DateTime(period.start.year, month + 1, 0),
        entries: entries,
      ),
  ];
}

MoneyBucket _bucket({
  required String label,
  required DateTime start,
  required DateTime end,
  required List<InsightEntry> entries,
}) {
  var income = 0;
  var expense = 0;
  final startIso = isoDate(start);
  final endIso = isoDate(end);
  for (final entry in entries) {
    if (entry.occurredOn.compareTo(startIso) < 0 ||
        entry.occurredOn.compareTo(endIso) > 0) {
      continue;
    }
    if (entry.kind == 'income') {
      income += entry.amountMinor;
    } else {
      expense += entry.amountMinor;
    }
  }
  return MoneyBucket(label: label, incomeMinor: income, expenseMinor: expense);
}
