import 'package:expense_tracker/core/csv/csv_export.dart';
import 'package:expense_tracker/core/insights/insight_math.dart';
import 'package:expense_tracker/core/period/period.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('week buckets place a Thursday expense on Thursday', () {
    final period = weekPeriodContaining(DateTime(2026, 12, 3));
    final buckets = buildBuckets(
      range: InsightRange.week,
      period: period,
      entries: const [
        InsightEntry(
          occurredOn: '2026-12-03',
          kind: 'expense',
          amountMinor: 15000,
          categoryName: 'Food',
          colorValue: 1,
        ),
      ],
    );
    expect(buckets, hasLength(7));
    expect(buckets[3].label, 'Thu');
    expect(buckets[3].expenseMinor, 15000);
    expect(buckets[0].expenseMinor, 0);
  });

  test('csv quotes commas and quotes', () {
    final csv = buildCsv(const [
      CsvRow(
        date: '2026-12-03',
        type: 'expense',
        category: 'Food, drink',
        amountMinor: 25050,
        note: 'He said "lunch"',
      ),
    ]);
    expect(
      csv,
      'date,type,category,amount,note\n'
      '2026-12-03,expense,"Food, drink",250.50,"He said ""lunch"""\n',
    );
  });
}
