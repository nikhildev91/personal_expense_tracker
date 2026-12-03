import 'package:expense_tracker/core/period/period.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final decemberThird = DateTime(2026, 12, 3);

  test('calendar month window starts on day 1', () {
    final period = monthPeriodContaining(decemberThird, 1);
    expect(isoDate(period.start), '2026-12-01');
    expect(isoDate(period.end), '2026-12-31');
    expect(formatMonthTitle(period, 1), 'Dec 2026');
  });

  test('custom month start wraps to the previous month', () {
    final before = monthPeriodContaining(decemberThird, 5);
    expect(isoDate(before.start), '2026-11-05');
    expect(isoDate(before.end), '2026-12-04');

    final onStart = monthPeriodContaining(DateTime(2026, 12, 5), 5);
    expect(isoDate(onStart.start), '2026-12-05');
    expect(isoDate(onStart.end), '2027-01-04');

    final stillInside = monthPeriodContaining(DateTime(2027, 1, 4), 5);
    expect(isoDate(stillInside.start), '2026-12-05');
    expect(isoDate(stillInside.end), '2027-01-04');
  });

  test('week starts on Monday', () {
    expect(decemberThird.weekday, DateTime.thursday);
    final week = weekPeriodContaining(decemberThird);
    expect(isoDate(week.start), '2026-11-30');
    expect(isoDate(week.end), '2026-12-06');
  });

  test('year is the calendar year', () {
    final year = yearPeriodContaining(decemberThird);
    expect(isoDate(year.start), '2026-01-01');
    expect(isoDate(year.end), '2026-12-31');
  });

  test('month offset follows the budget window', () {
    final next = monthByOffset(decemberThird, 5, 1);
    expect(isoDate(next.start), '2026-12-05');
    expect(isoDate(next.end), '2027-01-04');
  });

  test('day headings use today and yesterday', () {
    expect(formatDayHeading('2026-12-03', decemberThird), 'Today');
    expect(formatDayHeading('2026-12-02', decemberThird), 'Yesterday');
    expect(formatDayHeading('2026-11-30', decemberThird), '30 Nov 2026');
  });
}
