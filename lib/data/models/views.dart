class TransactionView {
  const TransactionView({
    required this.id,
    required this.amountMinor,
    required this.kind,
    required this.categoryId,
    required this.categoryName,
    required this.iconKey,
    required this.colorValue,
    required this.occurredOn,
    required this.note,
    required this.recurringRuleId,
    required this.occurrenceKey,
  });

  final int id;
  final int amountMinor;
  final String kind;
  final int categoryId;
  final String categoryName;
  final String iconKey;
  final int colorValue;
  final String occurredOn;
  final String note;
  final int? recurringRuleId;
  final String? occurrenceKey;
}

class BudgetView {
  const BudgetView({
    required this.id,
    required this.categoryId,
    required this.categoryName,
    required this.iconKey,
    required this.colorValue,
    required this.limitMinor,
    required this.categoryArchived,
  });

  final int id;
  final int? categoryId;
  final String? categoryName;
  final String? iconKey;
  final int? colorValue;
  final int limitMinor;
  final bool categoryArchived;
}

class RecurringView {
  const RecurringView({
    required this.id,
    required this.amountMinor,
    required this.kind,
    required this.categoryId,
    required this.categoryName,
    required this.iconKey,
    required this.colorValue,
    required this.note,
    required this.frequency,
    required this.dayOfMonth,
    required this.weekday,
    required this.nextDate,
    required this.active,
  });

  final int id;
  final int amountMinor;
  final String kind;
  final int categoryId;
  final String categoryName;
  final String iconKey;
  final int colorValue;
  final String note;
  final String frequency;
  final int? dayOfMonth;
  final int? weekday;
  final String nextDate;
  final bool active;
}

int sumKind(Iterable<TransactionView> items, String kind) {
  var total = 0;
  for (final item in items) {
    if (item.kind == kind) total += item.amountMinor;
  }
  return total;
}
