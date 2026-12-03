import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/entry_kind.dart';
import '../../core/money/money.dart';
import '../../core/period/period.dart';
import '../../core/recurrence/recurrence.dart';
import '../../core/theme/motion.dart';
import '../../data/database/app_database.dart';
import '../../data/models/views.dart';
import '../../data/settings/settings_controller.dart';
import '../../providers.dart';
import '../common/widgets.dart';

class RecurringScreen extends ConsumerWidget {
  const RecurringScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rules = ref.watch(recurringProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Recurring bills'),
        actions: [
          IconButton(
            tooltip: 'Add bill',
            onPressed: () => _openEditor(context),
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: rules.when(
        data: (items) {
          if (items.isEmpty) {
            return const EmptyState(
              icon: Icons.event_repeat_rounded,
              title: 'No recurring bills',
              message: 'Add rent, salary, or a subscription and it will be logged for you.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final rule = items[index];
              return Card(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
                  child: Row(
                    children: [
                      CategoryAvatar(
                        iconKey: rule.iconKey,
                        colorValue: rule.colorValue,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              rule.note.trim().isEmpty
                                  ? rule.categoryName
                                  : rule.note,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 2),
                            Text(_schedule(rule)),
                            const SizedBox(height: 4),
                            MoneyText(
                              minor: rule.amountMinor,
                              income: rule.kind == EntryKind.income,
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: rule.active,
                        onChanged: (value) {
                          ref
                              .read(ledgerRepositoryProvider)
                              .setRecurringActive(
                                id: rule.id,
                                active: value,
                                nextDate: rule.nextDate,
                                frequency: rule.frequency,
                                dayOfMonth: rule.dayOfMonth,
                                weekday: rule.weekday,
                              );
                        },
                      ),
                      IconButton(
                        tooltip: 'Stop bill',
                        onPressed: () => _confirmDelete(context, ref, rule),
                        icon: const Icon(Icons.delete_outline_rounded),
                      ),
                    ],
                  ),
                ),
              ).entrance(index: index);
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => EmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Could not load bills',
          message: '$error',
        ),
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    RecurringView rule,
  ) async {
    final remove = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Stop this bill?'),
        content: const Text('Past entries stay in your history.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Stop'),
          ),
        ],
      ),
    );
    if (remove == true) {
      await ref.read(databaseProvider).deleteRecurring(rule.id);
    }
  }
}

String _schedule(RecurringView rule) {
  final next = formatPrettyDate(parseIsoDate(rule.nextDate));
  if (rule.frequency == RecurrenceFrequency.weekly.name) {
    final weekday = weekdayLabels[(rule.weekday ?? DateTime.monday) - 1];
    return 'Every $weekday · next $next';
  }
  return 'Day ${rule.dayOfMonth ?? 1} each month · next $next';
}

Future<void> _openEditor(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => const _RecurringSheet(),
  );
}

class _RecurringSheet extends ConsumerStatefulWidget {
  const _RecurringSheet();

  @override
  ConsumerState<_RecurringSheet> createState() => _RecurringSheetState();
}

class _RecurringSheetState extends ConsumerState<_RecurringSheet> {
  final _note = TextEditingController();
  var _kind = EntryKind.expense;
  var _amount = AmountText.zero;
  var _frequency = RecurrenceFrequency.monthly;
  var _weekday = DateTime.now().weekday;
  var _day = DateTime.now().day > 28 ? 28 : DateTime.now().day;
  int? _categoryId;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _save(List<Category> categories) async {
    final categoryId =
        _categoryId ??
        categories.where((item) => item.kind == _kind).firstOrNull?.id;
    if (_amount.minor <= 0 || categoryId == null) return;
    final today = DateTime.now();
    final next = _frequency == RecurrenceFrequency.weekly
        ? initialWeeklyDate(today, _weekday)
        : initialMonthlyDate(today, _day);
    await ref
        .read(databaseProvider)
        .insertRecurring(
          amountMinor: _amount.minor,
          kind: _kind,
          categoryId: categoryId,
          note: _note.text.trim(),
          frequency: _frequency.name,
          dayOfMonth: _frequency == RecurrenceFrequency.monthly ? _day : null,
          weekday: _frequency == RecurrenceFrequency.weekly ? _weekday : null,
          nextDate: isoDate(next),
        );
    await ref.read(ledgerRepositoryProvider).catchUpRecurring(DateTime.now());
    HapticFeedback.lightImpact();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final categories =
        ref.watch(categoriesProvider).asData?.value ?? const <Category>[];
    final visible = categories.where((item) => item.kind == _kind).toList();
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 12 + bottom),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('New bill', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: EntryKind.expense, label: Text('Expense')),
                ButtonSegment(value: EntryKind.income, label: Text('Income')),
              ],
              selected: {_kind},
              onSelectionChanged: (value) => setState(() {
                _kind = value.first;
                _categoryId = null;
              }),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _note,
              decoration: const InputDecoration(
                labelText: 'Name',
                hintText: 'Rent',
              ),
            ),
            const SizedBox(height: 12),
            if (visible.isEmpty)
              const Text('Add a category for this type first.')
            else
              DropdownButtonFormField<int>(
                key: ValueKey(_kind),
                initialValue: _categoryId ?? visible.first.id,
                decoration: const InputDecoration(labelText: 'Category'),
                items: [
                  for (final category in visible)
                    DropdownMenuItem(
                      value: category.id,
                      child: Text(category.name),
                    ),
                ],
                onChanged: (value) => setState(() => _categoryId = value),
              ),
            const SizedBox(height: 12),
            SegmentedButton<RecurrenceFrequency>(
              segments: const [
                ButtonSegment(
                  value: RecurrenceFrequency.weekly,
                  label: Text('Weekly'),
                ),
                ButtonSegment(
                  value: RecurrenceFrequency.monthly,
                  label: Text('Monthly'),
                ),
              ],
              selected: {_frequency},
              onSelectionChanged: (value) =>
                  setState(() => _frequency = value.first),
            ),
            const SizedBox(height: 12),
            if (_frequency == RecurrenceFrequency.weekly)
              Wrap(
                spacing: 6,
                children: [
                  for (var day = DateTime.monday; day <= DateTime.sunday; day++)
                    ChoiceChip(
                      label: Text(weekdayLabels[day - 1]),
                      selected: _weekday == day,
                      onSelected: (_) => setState(() => _weekday = day),
                    ),
                ],
              )
            else
              DropdownButtonFormField<int>(
                initialValue: _day,
                decoration: const InputDecoration(labelText: 'Day of month'),
                items: [
                  for (var day = 1; day <= 28; day++)
                    DropdownMenuItem(value: day, child: Text('Day $day')),
                ],
                onChanged: (value) => setState(() => _day = value ?? _day),
              ),
            const SizedBox(height: 12),
            Center(
              child: Text(
                formatAmountTyping(
                  _amount.raw,
                  symbol: settings.currencySymbol,
                  currencyCode: settings.currencyCode,
                ),
                style: Theme.of(context).textTheme.headlineMedium,
              ),
            ),
            AmountKeypad(
              onDigit: (key) => setState(() => _amount = _amount.push(key)),
              onBackspace: () => setState(() => _amount = _amount.backspace()),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                onPressed: () => _save(categories),
                child: const Text('Save bill'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
