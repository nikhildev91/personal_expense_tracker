import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/period/period.dart';
import 'data/database/app_database.dart';
import 'data/ledger_repository.dart';
import 'data/models/views.dart';
import 'data/settings/settings_controller.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase();
  ref.onDispose(database.close);
  return database;
});

final ledgerRepositoryProvider = Provider<LedgerRepository>((ref) {
  return LedgerRepository(ref.watch(databaseProvider));
});

typedef ActivityQuery = ({
  String? kind,
  String? from,
  String? to,
  String search,
});

final categoriesProvider = StreamProvider<List<Category>>((ref) {
  return ref.watch(databaseProvider).watchCategories();
});

final allCategoriesProvider = StreamProvider<List<Category>>((ref) {
  return ref.watch(databaseProvider).watchCategories(includeArchived: true);
});

final activityProvider = StreamProvider.family
    .autoDispose<List<TransactionView>, ActivityQuery>((ref, query) {
      return ref
          .watch(databaseProvider)
          .watchTransactions(
            kind: query.kind,
            from: query.from,
            to: query.to,
            search: query.search,
          );
    });

final budgetsProvider = StreamProvider<List<BudgetView>>((ref) {
  return ref.watch(databaseProvider).watchBudgets();
});

final recurringProvider = StreamProvider<List<RecurringView>>((ref) {
  return ref.watch(databaseProvider).watchRecurring();
});

class MonthCursor extends Notifier<int> {
  @override
  int build() => 0;

  void shift(int delta) => state += delta;
}

final monthCursorProvider = NotifierProvider<MonthCursor, int>(MonthCursor.new);

final visibleMonthProvider = Provider<DatePeriod>((ref) {
  final offset = ref.watch(monthCursorProvider);
  final startDay = ref.watch(settingsProvider).monthStartDay;
  return monthByOffset(DateTime.now(), startDay, offset);
});

class InsightCursor extends Notifier<({InsightRange range, int offset})> {
  @override
  ({InsightRange range, int offset}) build() =>
      (range: InsightRange.month, offset: 0);

  void setRange(InsightRange range) => state = (range: range, offset: 0);

  void shift(int delta) =>
      state = (range: state.range, offset: state.offset + delta);
}

final insightCursorProvider =
    NotifierProvider<InsightCursor, ({InsightRange range, int offset})>(
      InsightCursor.new,
    );

final insightPeriodProvider = Provider<DatePeriod>((ref) {
  final cursor = ref.watch(insightCursorProvider);
  final startDay = ref.watch(settingsProvider).monthStartDay;
  return insightPeriod(DateTime.now(), startDay, cursor.range, cursor.offset);
});
