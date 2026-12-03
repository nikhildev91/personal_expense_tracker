import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/entry_kind.dart';
import '../../core/period/period.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/motion.dart';
import '../../data/models/views.dart';
import '../../providers.dart';
import '../common/widgets.dart';

class ActivityScreen extends ConsumerStatefulWidget {
  const ActivityScreen({super.key});

  @override
  ConsumerState<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends ConsumerState<ActivityScreen> {
  final _search = TextEditingController();
  String? _kind;
  var _thisMonth = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _delete(TransactionView item) async {
    await ref.read(databaseProvider).deleteTransaction(item.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${item.categoryName} removed'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () {
            ref
                .read(databaseProvider)
                .insertTransaction(
                  amountMinor: item.amountMinor,
                  kind: item.kind,
                  categoryId: item.categoryId,
                  occurredOn: item.occurredOn,
                  note: item.note,
                  recurringRuleId: item.recurringRuleId,
                  occurrenceKey: item.occurrenceKey,
                );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final period = ref.watch(visibleMonthProvider);
    final query = (
      kind: _kind,
      from: _thisMonth ? isoDate(period.start) : null,
      to: _thisMonth ? isoDate(period.end) : null,
      search: _search.text,
    );
    final transactions = ref.watch(activityProvider(query));
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Activity')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Search notes or categories',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear',
                        onPressed: () {
                          _search.clear();
                          setState(() {});
                        },
                        icon: const Icon(Icons.close_rounded),
                      ),
              ),
            ),
          ),
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                ChoiceChip(
                  label: const Text('All'),
                  selected: _kind == null,
                  onSelected: (_) => setState(() => _kind = null),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Expense'),
                  selected: _kind == EntryKind.expense,
                  onSelected: (_) => setState(() => _kind = EntryKind.expense),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Income'),
                  selected: _kind == EntryKind.income,
                  onSelected: (_) => setState(() => _kind = EntryKind.income),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: const Text('This month'),
                  selected: _thisMonth,
                  onSelected: (value) => setState(() => _thisMonth = value),
                ),
              ],
            ),
          ),
          Expanded(
            child: transactions.when(
              data: (items) {
                if (items.isEmpty) {
                  return const EmptyState(
                    icon: Icons.receipt_long_rounded,
                    title: 'No entries yet',
                    message:
                        'Add an expense or income and it will show up here.',
                  );
                }
                final groups = _groups(items);
                return SlidableAutoCloseBehavior(
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 100),
                    itemCount: groups.length,
                    itemBuilder: (context, index) {
                      final group = groups[index];
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                            child: Text(
                              formatDayHeading(group.iso, DateTime.now()),
                              style: Theme.of(context).textTheme.labelLarge
                                  ?.copyWith(color: scheme.onSurfaceVariant),
                            ),
                          ),
                          Card(
                            child: Column(
                              children: [
                                for (final item in group.items)
                                  Slidable(
                                    key: ValueKey(item.id),
                                    groupTag: 'transactions',
                                    endActionPane: ActionPane(
                                      motion: const DrawerMotion(),
                                      extentRatio: 0.52,
                                      children: [
                                        SlidableAction(
                                          onPressed: (_) => context.push(
                                            '/editor?id=${item.id}',
                                          ),
                                          backgroundColor: scheme.primary,
                                          foregroundColor: scheme.onPrimary,
                                          icon: Icons.edit_rounded,
                                          label: 'Edit',
                                        ),
                                        SlidableAction(
                                          onPressed: (_) => _delete(item),
                                          backgroundColor: expenseColor(
                                            Theme.of(context).brightness,
                                          ),
                                          foregroundColor: Colors.white,
                                          icon: Icons.delete_rounded,
                                          label: 'Delete',
                                        ),
                                      ],
                                    ),
                                    child: TransactionTile(
                                      item: item,
                                      onTap: () =>
                                          context.push('/editor?id=${item.id}'),
                                    ),
                                  ).entrance(index: index),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => EmptyState(
                icon: Icons.error_outline_rounded,
                title: 'Could not load entries',
                message: '$error',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DayGroup {
  _DayGroup(this.iso);

  final String iso;
  final items = <TransactionView>[];
}

List<_DayGroup> _groups(List<TransactionView> items) {
  final groups = <_DayGroup>[];
  for (final item in items) {
    if (groups.isEmpty || groups.last.iso != item.occurredOn) {
      groups.add(_DayGroup(item.occurredOn));
    }
    groups.last.items.add(item);
  }
  return groups;
}
