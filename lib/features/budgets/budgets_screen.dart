import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/budget/budget_math.dart';
import '../../core/entry_kind.dart';
import '../../core/icons/category_icons.dart';
import '../../core/money/money.dart';
import '../../core/period/period.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/motion.dart';
import '../../data/database/app_database.dart';
import '../../data/models/views.dart';
import '../../data/settings/settings_controller.dart';
import '../../providers.dart';
import '../common/widgets.dart';

class BudgetsScreen extends ConsumerWidget {
  const BudgetsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final period = ref.watch(visibleMonthProvider);
    final budgets = ref.watch(budgetsProvider);
    final categories = ref.watch(categoriesProvider);
    final transactions = ref.watch(
      activityProvider((
        kind: EntryKind.expense,
        from: isoDate(period.start),
        to: isoDate(period.end),
        search: '',
      )),
    );
    return Scaffold(
      appBar: AppBar(
        title: const Text('Budgets'),
        actions: [
          IconButton(
            tooltip: 'Recurring bills',
            onPressed: () => context.push('/recurring'),
            icon: const Icon(Icons.event_repeat_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'add-budget',
        onPressed: () {
          final categoryData = categories.asData?.value ?? const <Category>[];
          final budgetData = budgets.asData?.value ?? const <BudgetView>[];
          _openCreate(context, categoryData, budgetData);
        },
        icon: const Icon(Icons.add_rounded),
        label: const Text('Limit'),
      ),
      body: budgets.when(
        data: (budgetRows) {
          return transactions.when(
            data: (items) {
              final visible = budgetRows
                  .where(
                    (budget) =>
                        budget.categoryId == null || !budget.categoryArchived,
                  )
                  .toList();
              final overall = visible
                  .where((budget) => budget.categoryId == null)
                  .firstOrNull;
              final categoryBudgets = visible.where(
                (budget) => budget.categoryId != null,
              );
              final spent = sumKind(items, EntryKind.expense);
              return ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 110),
                children: [
                  PeriodSwitcher(
                    label: formatMonthTitle(period, settings.monthStartDay),
                    onPrevious: () =>
                        ref.read(monthCursorProvider.notifier).shift(-1),
                    onNext: () =>
                        ref.read(monthCursorProvider.notifier).shift(1),
                  ),
                  _OverallBudget(
                    budget: overall,
                    spent: spent,
                    onEdit: () => _openEditor(
                      context,
                      categoryId: null,
                      budgetId: overall?.id,
                      initialMinor: overall?.limitMinor ?? 0,
                      title: 'Overall budget',
                    ),
                  ).entrance(),
                  const SizedBox(height: 16),
                  Text(
                    'Categories',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  if (categoryBudgets.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(8),
                        child: EmptyState(
                          icon: Icons.category_rounded,
                          title: 'No category limits',
                          message:
                              'Add a limit for food, rent, or anything else.',
                        ),
                      ),
                    )
                  else
                    for (final budget in categoryBudgets)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _CategoryBudget(
                          budget: budget,
                          spent: _spentFor(items, budget.categoryId!),
                          onTap: () => _openEditor(
                            context,
                            categoryId: budget.categoryId,
                            budgetId: budget.id,
                            initialMinor: budget.limitMinor,
                            title: budget.categoryName ?? 'Category',
                          ),
                        ),
                      ).entrance(),
                ],
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => EmptyState(
              icon: Icons.error_outline_rounded,
              title: 'Could not load spending',
              message: '$error',
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => EmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Could not load budgets',
          message: '$error',
        ),
      ),
    );
  }

  void _openCreate(
    BuildContext context,
    List<Category> categories,
    List<BudgetView> budgets,
  ) {
    final taken = budgets.map((budget) => budget.categoryId).toSet();
    final choices = <({int? id, String label})>[
      if (!taken.contains(null)) (id: null, label: 'Overall'),
      for (final category in categories)
        if (category.kind == EntryKind.expense && !taken.contains(category.id))
          (id: category.id, label: category.name),
    ];
    if (choices.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Every category already has a limit')),
      );
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => _BudgetSheet(choices: choices),
    );
  }

  void _openEditor(
    BuildContext context, {
    required int? categoryId,
    required int? budgetId,
    required int initialMinor,
    required String title,
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => _BudgetSheet(
        choices: [(id: categoryId, label: title)],
        budgetId: budgetId,
        initialMinor: initialMinor,
        locked: true,
      ),
    );
  }
}

int _spentFor(List<TransactionView> items, int categoryId) {
  var total = 0;
  for (final item in items) {
    if (item.categoryId == categoryId) total += item.amountMinor;
  }
  return total;
}

class _OverallBudget extends StatelessWidget {
  const _OverallBudget({
    required this.budget,
    required this.spent,
    required this.onEdit,
  });

  final BudgetView? budget;
  final int spent;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    if (budget == null) {
      return Card(
        child: ListTile(
          leading: const Icon(Icons.flag_rounded),
          title: const Text('No overall limit yet'),
          subtitle: const Text('Set one to watch the whole month'),
          trailing: const Icon(Icons.add_rounded),
          onTap: onEdit,
        ),
      );
    }
    final snapshot = BudgetSnapshot(
      limitMinor: budget!.limitMinor,
      spentMinor: spent,
    );
    return _BudgetProgress(
      title: 'Overall',
      iconKey: 'savings',
      colorValue: 0xFF0F6E56,
      snapshot: snapshot,
      onTap: onEdit,
    );
  }
}

class _CategoryBudget extends StatelessWidget {
  const _CategoryBudget({
    required this.budget,
    required this.spent,
    required this.onTap,
  });

  final BudgetView budget;
  final int spent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _BudgetProgress(
      title: budget.categoryName ?? 'Category',
      iconKey: budget.iconKey ?? 'other',
      colorValue: budget.colorValue ?? 0xFF6E7781,
      snapshot: BudgetSnapshot(
        limitMinor: budget.limitMinor,
        spentMinor: spent,
      ),
      onTap: onTap,
    );
  }
}

class _BudgetProgress extends StatelessWidget {
  const _BudgetProgress({
    required this.title,
    required this.iconKey,
    required this.colorValue,
    required this.snapshot,
    required this.onTap,
  });

  final String title;
  final String iconKey;
  final int colorValue;
  final BudgetSnapshot snapshot;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final over = snapshot.isOverBudget;
    final color = over
        ? expenseColor(Theme.of(context).brightness)
        : colorFromValue(colorValue);
    final progress = snapshot.progress.clamp(0, 1).toDouble();
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CategoryAvatar(iconKey: iconKey, colorValue: colorValue),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  MoneyText(minor: snapshot.spentMinor),
                ],
              ),
              const SizedBox(height: 12),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: progress),
                duration: const Duration(milliseconds: 450),
                curve: Curves.easeOutCubic,
                builder: (context, value, _) {
                  return LinearProgressIndicator(
                    value: value,
                    minHeight: 8,
                    color: color,
                    backgroundColor: scheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(99),
                  );
                },
              ),
              const SizedBox(height: 8),
              Text(
                over ? 'Over budget' : 'On track',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: over ? color : scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 2),
              Row(
                children: [
                  Text(
                    over ? 'Over ' : 'Left ',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  MoneyText(
                    minor: snapshot.remainingMinor.abs(),
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(fontWeight: FontWeight.w700, color: color),
                  ),
                  const Spacer(),
                  Text('of ', style: Theme.of(context).textTheme.bodySmall),
                  MoneyText(
                    minor: snapshot.limitMinor,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BudgetSheet extends ConsumerStatefulWidget {
  const _BudgetSheet({
    required this.choices,
    this.budgetId,
    this.initialMinor = 0,
    this.locked = false,
  });

  final List<({int? id, String label})> choices;
  final int? budgetId;
  final int initialMinor;
  final bool locked;

  @override
  ConsumerState<_BudgetSheet> createState() => _BudgetSheetState();
}

class _BudgetSheetState extends ConsumerState<_BudgetSheet> {
  late int _selection;
  late AmountText _amount;

  @override
  void initState() {
    super.initState();
    _selection = widget.choices.first.id ?? -1;
    _amount = widget.initialMinor == 0
        ? AmountText.zero
        : AmountText(rawFromMinor(widget.initialMinor));
  }

  int? get _categoryId => _selection < 0 ? null : _selection;

  Future<void> _save() async {
    if (_amount.minor <= 0) return;
    await ref
        .read(databaseProvider)
        .upsertBudget(categoryId: _categoryId, limitMinor: _amount.minor);
    HapticFeedback.lightImpact();
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final id = widget.budgetId;
    if (id == null) return;
    await ref.read(databaseProvider).deleteBudget(id);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 16 + bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            widget.locked ? widget.choices.first.label : 'New limit',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          if (!widget.locked)
            DropdownButtonFormField<int>(
              initialValue: _selection,
              decoration: const InputDecoration(labelText: 'Applies to'),
              items: [
                for (final choice in widget.choices)
                  DropdownMenuItem(
                    value: choice.id ?? -1,
                    child: Text(choice.label),
                  ),
              ],
              onChanged: (value) =>
                  setState(() => _selection = value ?? _selection),
            ),
          const SizedBox(height: 12),
          Text(
            formatAmountTyping(
              _amount.raw,
              symbol: settings.currencySymbol,
              currencyCode: settings.currencyCode,
            ),
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 8),
          AmountKeypad(
            onDigit: (key) => setState(() => _amount = _amount.push(key)),
            onBackspace: () => setState(() => _amount = _amount.backspace()),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton(
              onPressed: _save,
              child: const Text('Save limit'),
            ),
          ),
          if (widget.budgetId != null)
            TextButton(onPressed: _delete, child: const Text('Remove limit')),
        ],
      ),
    );
  }
}
