import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/budget/budget_math.dart';
import '../../core/entry_kind.dart';
import '../../core/icons/category_icons.dart';
import '../../core/period/period.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/motion.dart';
import '../../data/models/views.dart';
import '../../data/settings/settings_controller.dart';
import '../../providers.dart';
import '../common/widgets.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final period = ref.watch(visibleMonthProvider);
    final transactions = ref.watch(
      activityProvider((
        kind: null,
        from: isoDate(period.start),
        to: isoDate(period.end),
        search: '',
      )),
    );
    final categories = ref.watch(categoriesProvider);
    final budgets = ref.watch(budgetsProvider);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Image.asset(
              'assets/brand/logo.png',
              width: 40,
              height: 40,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    greetingFor(DateTime.now()),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelLarge
                        ?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                  const Text(
                    'Expense Tracker',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) => context.push(value),
            itemBuilder: (context) => const [
              PopupMenuItem(value: '/categories', child: Text('Categories')),
              PopupMenuItem(
                value: '/recurring',
                child: Text('Recurring bills'),
              ),
              PopupMenuItem(value: '/settings', child: Text('Settings')),
            ],
          ),
        ],
      ),
      body: transactions.when(
        data: (items) {
          final income = sumKind(items, EntryKind.income);
          final expense = sumKind(items, EntryKind.expense);
          final balance = income - expense;
          final overall = budgets.asData?.value
              .where((budget) => budget.categoryId == null)
              .firstOrNull;
          final shortcuts =
              categories.asData?.value
                  .where((category) => category.kind == EntryKind.expense)
                  .take(12)
                  .toList() ??
              const [];
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 110),
            children: [
              PeriodSwitcher(
                label: formatMonthTitle(period, settings.monthStartDay),
                onPrevious: () =>
                    ref.read(monthCursorProvider.notifier).shift(-1),
                onNext: () => ref.read(monthCursorProvider.notifier).shift(1),
              ).entrance(),
              _BalanceCard(balance: balance).entrance(index: 1),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _StatCard(
                      label: 'Income',
                      minor: income,
                      color: incomeColor(Theme.of(context).brightness),
                      icon: Icons.arrow_downward_rounded,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _StatCard(
                      label: 'Expense',
                      minor: expense,
                      color: expenseColor(Theme.of(context).brightness),
                      icon: Icons.arrow_upward_rounded,
                    ),
                  ),
                ],
              ).entrance(index: 2),
              const SizedBox(height: 12),
              _BudgetCard(
                snapshot: overall == null
                    ? null
                    : BudgetSnapshot(
                        limitMinor: overall.limitMinor,
                        spentMinor: expense,
                      ),
              ).entrance(index: 3),
              if (shortcuts.isNotEmpty) ...[
                const SizedBox(height: 20),
                Text(
                  'Quick add',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 92,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: shortcuts.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final category = shortcuts[index];
                      final color = colorFromValue(category.colorValue);
                      return InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () => context.push(
                          '/editor?category=${category.id}&kind=${category.kind}',
                        ),
                        child: Ink(
                          width: 84,
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                categoryIcon(category.iconKey),
                                color: color,
                              ),
                              const SizedBox(height: 6),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                ),
                                child: Text(
                                  category.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelMedium,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
              const SizedBox(height: 20),
              Text('Recent', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              if (items.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(8),
                    child: EmptyState(
                      icon: Icons.add_rounded,
                      title: 'Nothing this month',
                      message: 'Tap Add to log the first entry.',
                    ),
                  ),
                )
              else
                Card(
                  child: Column(
                    children: [
                      for (final item in items.take(5))
                        TransactionTile(
                          item: item,
                          onTap: () => context.push('/editor?id=${item.id}'),
                        ),
                    ],
                  ),
                ).entrance(index: 4),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => EmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Could not load this month',
          message: '$error',
        ),
      ),
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.balance});

  final int balance;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: scheme.primary,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Balance',
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(color: scheme.onPrimary.withValues(alpha: 0.82)),
          ),
          const SizedBox(height: 6),
          AnimatedMoney(
            minor: balance,
            style: Theme.of(context).textTheme.displaySmall?.copyWith(
              color: scheme.onPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Income minus expenses',
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: scheme.onPrimary.withValues(alpha: 0.82)),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.minor,
    required this.color,
    required this.icon,
  });

  final String label;
  final int minor;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color),
            const SizedBox(height: 8),
            Text(label, style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 4),
            AnimatedMoney(
              minor: minor,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}

class _BudgetCard extends StatelessWidget {
  const _BudgetCard({required this.snapshot});

  final BudgetSnapshot? snapshot;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (snapshot == null) {
      return Card(
        child: ListTile(
          leading: const Icon(Icons.flag_rounded),
          title: const Text('Set a monthly budget'),
          subtitle: const Text('Track spending against a limit'),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => context.go('/budgets'),
        ),
      );
    }
    final progress = snapshot!.progress.clamp(0, 1).toDouble();
    final over = snapshot!.isOverBudget;
    final color = over
        ? expenseColor(Theme.of(context).brightness)
        : scheme.primary;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            SizedBox(
              width: 64,
              height: 64,
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: progress),
                duration: const Duration(milliseconds: 500),
                curve: Curves.easeOutCubic,
                builder: (context, value, _) {
                  return CircularProgressIndicator(
                    value: value,
                    strokeWidth: 7,
                    color: color,
                    backgroundColor: scheme.surfaceContainerHighest,
                  );
                },
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    over ? 'Over budget' : 'Monthly budget',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  MoneyText(
                    minor: snapshot!.remainingMinor.abs(),
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                  Text(
                    over ? 'over the limit' : 'left this month',
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
