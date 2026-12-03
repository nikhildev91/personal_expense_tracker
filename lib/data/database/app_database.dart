import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../../core/period/period.dart';
import '../models/views.dart';
import '../seed/default_categories.dart';

part 'app_database.g.dart';

enum CategoryRemoval { archived, deleted }

@DataClassName('Category')
class Categories extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get iconKey => text()();
  IntColumn get colorValue => integer()();
  TextColumn get kind => text()();
  BoolColumn get isSystem => boolean().withDefault(const Constant(false))();
  BoolColumn get archived => boolean().withDefault(const Constant(false))();
}

@DataClassName('LedgerEntry')
class LedgerEntries extends Table {
  @override
  String get tableName => 'transactions';

  IntColumn get id => integer().autoIncrement()();
  IntColumn get amountMinor => integer()();
  TextColumn get kind => text()();
  IntColumn get categoryId => integer().references(Categories, #id)();
  TextColumn get occurredOn => text()();
  TextColumn get note => text().withDefault(const Constant(''))();
  TextColumn get createdAt => text()();
  IntColumn get recurringRuleId => integer().nullable().references(
    RecurringRules,
    #id,
    onDelete: KeyAction.setNull,
  )();
  TextColumn get occurrenceKey => text().nullable().unique()();
}

@DataClassName('Budget')
class Budgets extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get categoryId => integer().nullable().unique().references(
    Categories,
    #id,
    onDelete: KeyAction.cascade,
  )();
  IntColumn get limitMinor => integer()();
}

@DataClassName('RecurringRule')
class RecurringRules extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get amountMinor => integer()();
  TextColumn get kind => text()();
  IntColumn get categoryId => integer().references(Categories, #id)();
  TextColumn get note => text().withDefault(const Constant(''))();
  TextColumn get frequency => text()();
  IntColumn get dayOfMonth => integer().nullable()();
  IntColumn get weekday => integer().nullable()();
  TextColumn get nextDate => text()();
  BoolColumn get active => boolean().withDefault(const Constant(true))();
}

@DriftDatabase(tables: [Categories, LedgerEntries, Budgets, RecurringRules])
class AppDatabase extends _$AppDatabase {
  AppDatabase({QueryExecutor? executor})
    : super(
        executor ??
            driftDatabase(
              name: 'expense_tracker',
              web: DriftWebOptions(
                sqlite3Wasm: Uri.parse('sqlite3.wasm'),
                driftWorker: Uri.parse('drift_worker.js'),
              ),
            ),
      );

  @override
  int get schemaVersion => 1;

  Future<void> seedIfEmpty() async {
    final existing = await select(categories).get();
    if (existing.isNotEmpty) return;
    await batch((batch) {
      batch.insertAll(categories, [
        for (final seed in defaultCategories)
          CategoriesCompanion.insert(
            name: seed.name,
            iconKey: seed.iconKey,
            colorValue: seed.colorValue,
            kind: seed.kind,
            isSystem: const Value(true),
          ),
      ]);
    });
  }

  Stream<List<Category>> watchCategories({bool includeArchived = false}) {
    final query = select(categories)
      ..orderBy([(row) => OrderingTerm.asc(row.name)]);
    if (!includeArchived) {
      query.where((row) => row.archived.equals(false));
    }
    return query.watch();
  }

  Future<void> insertCategory({
    required String name,
    required String iconKey,
    required int colorValue,
    required String kind,
  }) {
    return into(categories).insert(
      CategoriesCompanion.insert(
        name: name,
        iconKey: iconKey,
        colorValue: colorValue,
        kind: kind,
      ),
    );
  }

  Future<void> updateCategory({
    required int id,
    required String name,
    required String iconKey,
    required int colorValue,
  }) {
    return (update(categories)..where((row) => row.id.equals(id))).write(
      CategoriesCompanion(
        name: Value(name),
        iconKey: Value(iconKey),
        colorValue: Value(colorValue),
      ),
    );
  }

  Future<CategoryRemoval> removeCategory(int id) async {
    final usedByTransaction =
        await (select(ledgerEntries)
              ..where((row) => row.categoryId.equals(id))
              ..limit(1))
            .get();
    final usedByRule =
        await (select(recurringRules)
              ..where((row) => row.categoryId.equals(id))
              ..limit(1))
            .get();
    await (delete(budgets)..where((row) => row.categoryId.equals(id))).go();
    if (usedByTransaction.isNotEmpty || usedByRule.isNotEmpty) {
      await (update(categories)..where((row) => row.id.equals(id))).write(
        const CategoriesCompanion(archived: Value(true)),
      );
      return CategoryRemoval.archived;
    }
    await (delete(categories)..where((row) => row.id.equals(id))).go();
    return CategoryRemoval.deleted;
  }

  Future<void> restoreCategory(int id) {
    return (update(categories)..where((row) => row.id.equals(id))).write(
      const CategoriesCompanion(archived: Value(false)),
    );
  }

  Stream<List<TransactionView>> watchTransactions({
    String? kind,
    String? from,
    String? to,
    String? search,
  }) {
    final query = select(ledgerEntries).join([
      innerJoin(categories, categories.id.equalsExp(ledgerEntries.categoryId)),
    ]);
    if (kind != null) query.where(ledgerEntries.kind.equals(kind));
    if (from != null) {
      query.where(ledgerEntries.occurredOn.isBiggerOrEqualValue(from));
    }
    if (to != null) {
      query.where(ledgerEntries.occurredOn.isSmallerOrEqualValue(to));
    }
    query.orderBy([
      OrderingTerm.desc(ledgerEntries.occurredOn),
      OrderingTerm.desc(ledgerEntries.id),
    ]);
    return query.watch().map((rows) => _filterSearch(rows, search));
  }

  Future<List<TransactionView>> allTransactions() async {
    final query = select(ledgerEntries).join([
      innerJoin(categories, categories.id.equalsExp(ledgerEntries.categoryId)),
    ])..orderBy([OrderingTerm.asc(ledgerEntries.occurredOn)]);
    final rows = await query.get();
    return rows.map(_mapTransaction).toList();
  }

  Future<TransactionView?> getTransaction(int id) async {
    final query = select(ledgerEntries).join([
      innerJoin(categories, categories.id.equalsExp(ledgerEntries.categoryId)),
    ])..where(ledgerEntries.id.equals(id));
    final row = await query.getSingleOrNull();
    if (row == null) return null;
    return _mapTransaction(row);
  }

  Future<void> insertTransaction({
    required int amountMinor,
    required String kind,
    required int categoryId,
    required String occurredOn,
    required String note,
    int? recurringRuleId,
    String? occurrenceKey,
  }) async {
    if (occurrenceKey != null) {
      final existing =
          await (select(ledgerEntries)
                ..where((row) => row.occurrenceKey.equals(occurrenceKey)))
              .getSingleOrNull();
      if (existing != null) return;
    }
    await into(ledgerEntries).insert(
      LedgerEntriesCompanion.insert(
        amountMinor: amountMinor,
        kind: kind,
        categoryId: categoryId,
        occurredOn: occurredOn,
        note: Value(note),
        createdAt: isoNow(),
        recurringRuleId: Value(recurringRuleId),
        occurrenceKey: Value(occurrenceKey),
      ),
    );
  }

  Future<void> updateTransaction({
    required int id,
    required int amountMinor,
    required String kind,
    required int categoryId,
    required String occurredOn,
    required String note,
  }) {
    return (update(ledgerEntries)..where((row) => row.id.equals(id))).write(
      LedgerEntriesCompanion(
        amountMinor: Value(amountMinor),
        kind: Value(kind),
        categoryId: Value(categoryId),
        occurredOn: Value(occurredOn),
        note: Value(note),
      ),
    );
  }

  Future<void> deleteTransaction(int id) {
    return (delete(ledgerEntries)..where((row) => row.id.equals(id))).go();
  }

  Stream<List<BudgetView>> watchBudgets() {
    final query = select(budgets).join([
      leftOuterJoin(categories, categories.id.equalsExp(budgets.categoryId)),
    ])..orderBy([OrderingTerm.asc(categories.name)]);
    return query.watch().map((rows) => rows.map(_mapBudget).toList());
  }

  Future<void> upsertBudget({int? categoryId, required int limitMinor}) async {
    final existing =
        await (select(budgets)..where(
              (row) => categoryId == null
                  ? row.categoryId.isNull()
                  : row.categoryId.equals(categoryId),
            ))
            .getSingleOrNull();
    if (existing == null) {
      await into(budgets).insert(
        BudgetsCompanion.insert(
          categoryId: Value(categoryId),
          limitMinor: limitMinor,
        ),
      );
      return;
    }
    await (update(budgets)..where((row) => row.id.equals(existing.id))).write(
      BudgetsCompanion(limitMinor: Value(limitMinor)),
    );
  }

  Future<void> deleteBudget(int id) {
    return (delete(budgets)..where((row) => row.id.equals(id))).go();
  }

  Future<List<RecurringRule>> activeRecurring() {
    return (select(recurringRules)
          ..where((row) => row.active.equals(true))
          ..orderBy([(row) => OrderingTerm.asc(row.nextDate)]))
        .get();
  }

  Stream<List<RecurringView>> watchRecurring() {
    final query = select(recurringRules).join([
      innerJoin(categories, categories.id.equalsExp(recurringRules.categoryId)),
    ])..orderBy([OrderingTerm.asc(recurringRules.nextDate)]);
    return query.watch().map((rows) => rows.map(_mapRecurring).toList());
  }

  Future<void> insertRecurring({
    required int amountMinor,
    required String kind,
    required int categoryId,
    required String note,
    required String frequency,
    int? dayOfMonth,
    int? weekday,
    required String nextDate,
  }) {
    return into(recurringRules).insert(
      RecurringRulesCompanion.insert(
        amountMinor: amountMinor,
        kind: kind,
        categoryId: categoryId,
        note: Value(note),
        frequency: frequency,
        dayOfMonth: Value(dayOfMonth),
        weekday: Value(weekday),
        nextDate: nextDate,
      ),
    );
  }

  Future<void> updateRecurringSchedule({
    required int id,
    required bool active,
    required String nextDate,
  }) {
    return (update(recurringRules)..where((row) => row.id.equals(id))).write(
      RecurringRulesCompanion(active: Value(active), nextDate: Value(nextDate)),
    );
  }

  Future<void> deleteRecurring(int id) {
    return (delete(recurringRules)..where((row) => row.id.equals(id))).go();
  }

  Future<void> eraseAll() async {
    await transaction(() async {
      await delete(ledgerEntries).go();
      await delete(budgets).go();
      await delete(recurringRules).go();
      await delete(categories).go();
    });
    await seedIfEmpty();
  }

  List<TransactionView> _filterSearch(List<TypedResult> rows, String? search) {
    final items = rows.map(_mapTransaction).toList();
    final needle = search?.trim().toLowerCase() ?? '';
    if (needle.isEmpty) return items;
    return [
      for (final item in items)
        if (item.note.toLowerCase().contains(needle) ||
            item.categoryName.toLowerCase().contains(needle))
          item,
    ];
  }

  TransactionView _mapTransaction(TypedResult row) {
    final entry = row.readTable(ledgerEntries);
    final category = row.readTable(categories);
    return TransactionView(
      id: entry.id,
      amountMinor: entry.amountMinor,
      kind: entry.kind,
      categoryId: entry.categoryId,
      categoryName: category.name,
      iconKey: category.iconKey,
      colorValue: category.colorValue,
      occurredOn: entry.occurredOn,
      note: entry.note,
      recurringRuleId: entry.recurringRuleId,
      occurrenceKey: entry.occurrenceKey,
    );
  }

  BudgetView _mapBudget(TypedResult row) {
    final budget = row.readTable(budgets);
    final category = row.readTableOrNull(categories);
    return BudgetView(
      id: budget.id,
      categoryId: budget.categoryId,
      categoryName: category?.name,
      iconKey: category?.iconKey,
      colorValue: category?.colorValue,
      limitMinor: budget.limitMinor,
      categoryArchived: category?.archived ?? false,
    );
  }

  RecurringView _mapRecurring(TypedResult row) {
    final rule = row.readTable(recurringRules);
    final category = row.readTable(categories);
    return RecurringView(
      id: rule.id,
      amountMinor: rule.amountMinor,
      kind: rule.kind,
      categoryId: rule.categoryId,
      categoryName: category.name,
      iconKey: category.iconKey,
      colorValue: category.colorValue,
      note: rule.note,
      frequency: rule.frequency,
      dayOfMonth: rule.dayOfMonth,
      weekday: rule.weekday,
      nextDate: rule.nextDate,
      active: rule.active,
    );
  }
}
