import 'package:expense_tracker/core/period/period.dart';
import 'package:expense_tracker/core/recurrence/recurrence.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('weekly and monthly dates advance from the due day', () {
    expect(
      isoDate(
        nextOccurrence(
          from: DateTime(2026, 12, 3),
          frequency: RecurrenceFrequency.weekly,
        ),
      ),
      '2026-12-10',
    );
    expect(
      isoDate(
        nextOccurrence(
          from: DateTime(2026, 12, 15),
          frequency: RecurrenceFrequency.monthly,
          dayOfMonth: 15,
        ),
      ),
      '2027-01-15',
    );
    expect(
      isoDate(addMonthsClamped(DateTime(2026, 1, 31), 1, 31)),
      '2026-02-28',
    );
    expect(
      isoDate(addMonthsClamped(DateTime(2026, 2, 28), 1, 31)),
      '2026-03-31',
    );
  });

  test('first due date includes today when it matches', () {
    expect(
      isoDate(initialMonthlyDate(DateTime(2026, 12, 3), 15)),
      '2026-12-15',
    );
    expect(
      isoDate(initialMonthlyDate(DateTime(2026, 12, 20), 15)),
      '2027-01-15',
    );
    expect(
      isoDate(initialMonthlyDate(DateTime(2026, 12, 15), 15)),
      '2026-12-15',
    );
    expect(
      isoDate(initialWeeklyDate(DateTime(2026, 12, 3), DateTime.monday)),
      '2026-12-07',
    );
    expect(
      isoDate(initialWeeklyDate(DateTime(2026, 12, 3), DateTime.thursday)),
      '2026-12-03',
    );
  });

  test('paused rules skip missed dates without inserting them', () {
    expect(
      isoDate(
        rollForward(
          next: DateTime(2026, 1, 1),
          today: DateTime(2026, 12, 3),
          frequency: RecurrenceFrequency.weekly,
        ),
      ),
      '2026-12-03',
    );
    expect(
      isoDate(
        rollForward(
          next: DateTime(2026, 1, 1),
          today: DateTime(2026, 12, 4),
          frequency: RecurrenceFrequency.weekly,
        ),
      ),
      '2026-12-10',
    );
  });

  test('catch-up inserts due bills and caps a long gap', () {
    final monthly = planCatchUp(
      nextDate: DateTime(2026, 11, 1),
      today: DateTime(2026, 12, 3),
      frequency: RecurrenceFrequency.monthly,
      dayOfMonth: 1,
    );
    expect(monthly.dates.map(isoDate).toList(), ['2026-11-01', '2026-12-01']);
    expect(isoDate(monthly.nextDate), '2027-01-01');

    final weekly = planCatchUp(
      nextDate: DateTime(2024, 1, 1),
      today: DateTime(2026, 12, 3),
      frequency: RecurrenceFrequency.weekly,
    );
    expect(weekly.dates, hasLength(36));
    expect(weekly.dates.last.isBefore(DateTime(2026, 12, 3)), isTrue);
    expect(weekly.nextDate.isBefore(DateTime(2026, 12, 3)), isFalse);
  });
}
