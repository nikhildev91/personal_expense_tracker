class BudgetSnapshot {
  const BudgetSnapshot({required this.limitMinor, required this.spentMinor});

  final int limitMinor;
  final int spentMinor;

  int get remainingMinor => limitMinor - spentMinor;

  bool get isOverBudget => spentMinor > limitMinor;

  double get progress {
    if (limitMinor <= 0) return spentMinor > 0 ? 1 : 0;
    return spentMinor / limitMinor;
  }
}
