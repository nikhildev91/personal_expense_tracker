import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/settings/settings_controller.dart';
import '../../providers.dart';
import 'csv_share.dart';
import 'currency_editor.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Text('Appearance', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          SegmentedButton<ThemeMode>(
            segments: const [
              ButtonSegment(value: ThemeMode.system, label: Text('System')),
              ButtonSegment(value: ThemeMode.light, label: Text('Light')),
              ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
            ],
            selected: {settings.themeMode},
            onSelectionChanged: (value) {
              ref.read(settingsProvider.notifier).setTheme(value.first);
            },
          ),
          const SizedBox(height: 24),
          const CurrencyEditor(),
          Text('Month', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
            'Starts on day ${settings.monthStartDay}',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          Slider(
            min: 1,
            max: 28,
            divisions: 27,
            label: '${settings.monthStartDay}',
            value: settings.monthStartDay.toDouble(),
            onChanged: (value) {
              ref.read(settingsProvider.notifier).setMonthStart(value.round());
            },
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.share_rounded),
                  title: const Text('Export CSV'),
                  subtitle: const Text('Date, type, category, amount, note'),
                  onTap: () => _export(context, ref),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(
                    Icons.delete_forever_rounded,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  title: const Text('Erase all data'),
                  subtitle: const Text('Removes entries, budgets, and bills'),
                  onTap: () => _erase(context, ref),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Expense Tracker stays on this phone.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _export(BuildContext context, WidgetRef ref) async {
    final csv = await ref.read(ledgerRepositoryProvider).exportCsv();
    final lines = csv.split('\n').where((line) => line.isNotEmpty).length;
    if (!context.mounted) return;
    if (lines < 2) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Nothing to export yet')));
      return;
    }
    await shareCsv(csv);
  }

  Future<void> _erase(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Erase everything?'),
        content: const Text(
          'This removes transactions, budgets, recurring bills, and custom categories. Currency and theme stay.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Erase'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(databaseProvider).eraseAll();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('All entries erased')));
  }
}
