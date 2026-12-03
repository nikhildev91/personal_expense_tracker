import '../core/csv/csv_export.dart';
import '../core/period/period.dart';
import '../core/recurrence/recurrence.dart';
import 'database/app_database.dart';

class LedgerRepository {
  LedgerRepository(this.database);

  final AppDatabase database;

  Future<void> catchUpRecurring(DateTime now) async {
    final rules = await database.activeRecurring();
    for (final rule in rules) {
      final frequency = frequencyFromName(rule.frequency);
      final plan = planCatchUp(
        nextDate: parseIsoDate(rule.nextDate),
        today: now,
        frequency: frequency,
        dayOfMonth: rule.dayOfMonth,
        weekday: rule.weekday,
      );
      for (final date in plan.dates) {
        final occurredOn = isoDate(date);
        await database.insertTransaction(
          amountMinor: rule.amountMinor,
          kind: rule.kind,
          categoryId: rule.categoryId,
          occurredOn: occurredOn,
          note: rule.note,
          recurringRuleId: rule.id,
          occurrenceKey: '${rule.id}|$occurredOn',
        );
      }
      final next = isoDate(plan.nextDate);
      if (next != rule.nextDate) {
        await database.updateRecurringSchedule(
          id: rule.id,
          active: true,
          nextDate: next,
        );
      }
    }
  }

  Future<void> setRecurringActive({
    required int id,
    required bool active,
    required String nextDate,
    required String frequency,
    int? dayOfMonth,
    int? weekday,
  }) async {
    var next = nextDate;
    if (active) {
      next = isoDate(
        rollForward(
          next: parseIsoDate(nextDate),
          today: DateTime.now(),
          frequency: frequencyFromName(frequency),
          dayOfMonth: dayOfMonth,
          weekday: weekday,
        ),
      );
    }
    await database.updateRecurringSchedule(
      id: id,
      active: active,
      nextDate: next,
    );
    if (active) await catchUpRecurring(DateTime.now());
  }

  Future<String> exportCsv() async {
    final rows = await database.allTransactions();
    return buildCsv([
      for (final row in rows)
        CsvRow(
          date: row.occurredOn,
          type: row.kind,
          category: row.categoryName,
          amountMinor: row.amountMinor,
          note: row.note,
        ),
    ]);
  }
}
