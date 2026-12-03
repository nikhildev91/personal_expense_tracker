import 'package:expense_tracker/core/budget/budget_math.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('remaining budget and progress', () {
    const under = BudgetSnapshot(limitMinor: 10000, spentMinor: 2500);
    expect(under.remainingMinor, 7500);
    expect(under.isOverBudget, isFalse);
    expect(under.progress, 0.25);

    const over = BudgetSnapshot(limitMinor: 100, spentMinor: 150);
    expect(over.remainingMinor, -50);
    expect(over.isOverBudget, isTrue);
    expect(over.progress, 1.5);
  });

  test('empty limit stays calm until money is spent', () {
    const empty = BudgetSnapshot(limitMinor: 0, spentMinor: 0);
    expect(empty.progress, 0);
    expect(empty.isOverBudget, isFalse);

    const spent = BudgetSnapshot(limitMinor: 0, spentMinor: 10);
    expect(spent.progress, 1);
    expect(spent.isOverBudget, isTrue);
  });
}
