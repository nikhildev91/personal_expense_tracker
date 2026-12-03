import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/entry_kind.dart';
import '../../core/icons/category_icons.dart';
import '../../core/theme/motion.dart';
import '../../data/database/app_database.dart';
import '../../providers.dart';
import '../common/widgets.dart';

class CategoriesScreen extends ConsumerWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(allCategoriesProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Categories'),
        actions: [
          IconButton(
            tooltip: 'Add category',
            onPressed: () => _openEditor(context),
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: categories.when(
        data: (items) {
          final active = items.where((item) => !item.archived).toList();
          final archived = items.where((item) => item.archived).toList();
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            children: [
              _Section(
                title: 'Expenses',
                items: active
                    .where((item) => item.kind == EntryKind.expense)
                    .toList(),
              ),
              const SizedBox(height: 16),
              _Section(
                title: 'Income',
                items: active
                    .where((item) => item.kind == EntryKind.income)
                    .toList(),
              ),
              if (archived.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(
                  'Archived',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Card(
                  child: Column(
                    children: [
                      for (final item in archived)
                        ListTile(
                          leading: CategoryAvatar(
                            iconKey: item.iconKey,
                            colorValue: item.colorValue,
                          ),
                          title: Text(item.name),
                          trailing: TextButton(
                            onPressed: () => ref
                                .read(databaseProvider)
                                .restoreCategory(item.id),
                            child: const Text('Restore'),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => EmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Could not load categories',
          message: '$error',
        ),
      ),
    );
  }
}

class _Section extends ConsumerWidget {
  const _Section({required this.title, required this.items});

  final String title;
  final List<Category> items;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        if (items.isEmpty)
          Text(
            'None yet',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          )
        else
          Card(
            child: Column(
              children: [
                for (var index = 0; index < items.length; index++)
                  ListTile(
                    leading: CategoryAvatar(
                      iconKey: items[index].iconKey,
                      colorValue: items[index].colorValue,
                    ),
                    title: Text(items[index].name),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _openEditor(context, existing: items[index]),
                  ).entrance(index: index),
              ],
            ),
          ),
      ],
    );
  }
}

Future<void> _openEditor(BuildContext context, {Category? existing}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => _CategorySheet(existing: existing),
  );
}

class _CategorySheet extends ConsumerStatefulWidget {
  const _CategorySheet({this.existing});

  final Category? existing;

  @override
  ConsumerState<_CategorySheet> createState() => _CategorySheetState();
}

class _CategorySheetState extends ConsumerState<_CategorySheet> {
  late final TextEditingController _name;
  late String _kind;
  late String _iconKey;
  late int _colorValue;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _name = TextEditingController(text: existing?.name ?? '');
    _kind = existing?.kind ?? EntryKind.expense;
    _iconKey = existing?.iconKey ?? 'restaurant';
    _colorValue = existing?.colorValue ?? categoryPalette.first;
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    final database = ref.read(databaseProvider);
    final existing = widget.existing;
    if (existing == null) {
      await database.insertCategory(
        name: name,
        iconKey: _iconKey,
        colorValue: _colorValue,
        kind: _kind,
      );
    } else {
      await database.updateCategory(
        id: existing.id,
        name: name,
        iconKey: _iconKey,
        colorValue: _colorValue,
      );
    }
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _remove() async {
    final existing = widget.existing;
    if (existing == null) return;
    final result = await ref.read(databaseProvider).removeCategory(existing.id);
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          result == CategoryRemoval.archived
              ? 'Category archived. Past entries stay.'
              : 'Category deleted.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    final editing = widget.existing != null;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 16 + bottom),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              editing ? 'Edit category' : 'New category',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Name'),
            ),
            if (!editing) ...[
              const SizedBox(height: 12),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                    value: EntryKind.expense,
                    label: Text('Expense'),
                  ),
                  ButtonSegment(value: EntryKind.income, label: Text('Income')),
                ],
                selected: {_kind},
                onSelectionChanged: (value) =>
                    setState(() => _kind = value.first),
              ),
            ],
            const SizedBox(height: 16),
            Text('Icon', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final entry in categoryIcons.entries)
                  InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => setState(() => _iconKey = entry.key),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: _iconKey == entry.key
                            ? colorFromValue(_colorValue).withValues(alpha: 0.2)
                            : Theme.of(context)
                                  .colorScheme
                                  .surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        entry.value,
                        color: colorFromValue(_colorValue),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text('Color', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final color in categoryPalette)
                  GestureDetector(
                    onTap: () => setState(() => _colorValue = color),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: colorFromValue(color),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _colorValue == color
                              ? Theme.of(context).colorScheme.onSurface
                              : Colors.transparent,
                          width: 2,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                onPressed: _save,
                child: const Text('Save category'),
              ),
            ),
            if (editing)
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: _remove,
                  child: const Text('Archive or delete'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
