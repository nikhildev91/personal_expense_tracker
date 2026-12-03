import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/entry_kind.dart';
import '../../core/icons/category_icons.dart';
import '../../core/money/money.dart';
import '../../core/period/period.dart';
import '../../data/database/app_database.dart';
import '../../data/settings/settings_controller.dart';
import '../../providers.dart';
import '../common/widgets.dart';

class EditorScreen extends ConsumerStatefulWidget {
  const EditorScreen({
    super.key,
    this.transactionId,
    this.initialCategoryId,
    this.initialKind,
  });

  final int? transactionId;
  final int? initialCategoryId;
  final String? initialKind;

  @override
  ConsumerState<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends ConsumerState<EditorScreen> {
  final _note = TextEditingController();
  var _kind = EntryKind.expense;
  var _amount = AmountText.zero;
  var _date = DateTime.now();
  int? _categoryId;
  var _loading = false;

  @override
  void initState() {
    super.initState();
    _date = dateOnly(DateTime.now());
    _kind = widget.initialKind == EntryKind.income
        ? EntryKind.income
        : EntryKind.expense;
    _categoryId = widget.initialCategoryId;
    if (widget.transactionId != null) {
      _loading = true;
      Future<void>.microtask(_load);
    }
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final item = await ref
        .read(databaseProvider)
        .getTransaction(widget.transactionId!);
    if (!mounted) return;
    if (item == null) {
      context.pop();
      return;
    }
    setState(() {
      _kind = item.kind;
      _amount = AmountText(rawFromMinor(item.amountMinor));
      _date = parseIsoDate(item.occurredOn);
      _categoryId = item.categoryId;
      _note.text = item.note;
      _loading = false;
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _date = dateOnly(picked));
  }

  Future<void> _save() async {
    if (_amount.minor <= 0) {
      _message('Enter an amount');
      return;
    }
    if (_categoryId == null) {
      _message('Choose a category');
      return;
    }
    final database = ref.read(databaseProvider);
    final note = _note.text.trim();
    final occurredOn = isoDate(_date);
    if (widget.transactionId == null) {
      await database.insertTransaction(
        amountMinor: _amount.minor,
        kind: _kind,
        categoryId: _categoryId!,
        occurredOn: occurredOn,
        note: note,
      );
    } else {
      await database.updateTransaction(
        id: widget.transactionId!,
        amountMinor: _amount.minor,
        kind: _kind,
        categoryId: _categoryId!,
        occurredOn: occurredOn,
        note: note,
      );
    }
    HapticFeedback.lightImpact();
    if (mounted) context.pop();
  }

  void _message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final categories = ref.watch(categoriesProvider);
    final editing = widget.transactionId != null;
    return Scaffold(
      appBar: AppBar(title: Text(editing ? 'Edit entry' : 'Add entry')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                    children: [
                      SegmentedButton<String>(
                        segments: const [
                          ButtonSegment(
                            value: EntryKind.expense,
                            label: Text('Expense'),
                            icon: Icon(Icons.arrow_upward_rounded),
                          ),
                          ButtonSegment(
                            value: EntryKind.income,
                            label: Text('Income'),
                            icon: Icon(Icons.arrow_downward_rounded),
                          ),
                        ],
                        selected: {_kind},
                        onSelectionChanged: (value) {
                          setState(() {
                            _kind = value.first;
                            _categoryId = null;
                          });
                        },
                      ),
                      const SizedBox(height: 20),
                      Text(
                        formatAmountTyping(
                          _amount.raw,
                          symbol: settings.currencySymbol,
                          currencyCode: settings.currencyCode,
                        ),
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.displaySmall
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _note,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: const InputDecoration(
                          labelText: 'Note',
                          hintText: 'Optional',
                        ),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: _pickDate,
                        icon: const Icon(Icons.calendar_today_rounded),
                        label: Text(formatPrettyDate(_date)),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Category',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      categories.when(
                        data: (items) {
                          final visible = items
                              .where((item) => item.kind == _kind)
                              .toList();
                          if (visible.isEmpty) {
                            return const Text('Add a category first.');
                          }
                          return Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final item in visible)
                                _CategoryChoice(
                                  category: item,
                                  selected: item.id == _categoryId,
                                  onTap: () =>
                                      setState(() => _categoryId = item.id),
                                ),
                            ],
                          );
                        },
                        loading: () => const LinearProgressIndicator(),
                        error: (error, _) => Text('$error'),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                  child: Column(
                    children: [
                      AmountKeypad(
                        onDigit: (key) =>
                            setState(() => _amount = _amount.push(key)),
                        onBackspace: () =>
                            setState(() => _amount = _amount.backspace()),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: FilledButton(
                          onPressed: _save,
                          child: const Text('Save'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

class _CategoryChoice extends StatelessWidget {
  const _CategoryChoice({
    required this.category,
    required this.selected,
    required this.onTap,
  });

  final Category category;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = colorFromValue(category.colorValue);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      decoration: BoxDecoration(
        color: selected
            ? color.withValues(alpha: 0.16)
            : scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: selected ? color : Colors.transparent,
          width: 2,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(categoryIcon(category.iconKey), color: color, size: 20),
              const SizedBox(width: 6),
              Text(category.name),
            ],
          ),
        ),
      ),
    );
  }
}
