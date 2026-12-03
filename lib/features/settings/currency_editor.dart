import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/settings/settings_controller.dart';

const currencyPresets = [
  ('INR', '₹'),
  ('USD', r'$'),
  ('EUR', '€'),
  ('GBP', '£'),
];

Future<void> showCurrencySheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) {
      return const Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: CurrencyEditor(),
      );
    },
  );
}

class CurrencyEditor extends ConsumerStatefulWidget {
  const CurrencyEditor({super.key});

  @override
  ConsumerState<CurrencyEditor> createState() => _CurrencyEditorState();
}

class _CurrencyEditorState extends ConsumerState<CurrencyEditor> {
  late final TextEditingController _code;
  late final TextEditingController _symbol;

  @override
  void initState() {
    super.initState();
    final settings = ref.read(settingsProvider);
    _code = TextEditingController(text: settings.currencyCode);
    _symbol = TextEditingController(text: settings.currencySymbol);
  }

  @override
  void dispose() {
    _code.dispose();
    _symbol.dispose();
    super.dispose();
  }

  Future<void> _apply(String code, String symbol) async {
    _code.text = code;
    _symbol.text = symbol;
    await ref
        .read(settingsProvider.notifier)
        .setCurrency(code: code, symbol: symbol);
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Currency', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children: [
            for (final preset in currencyPresets)
              ChoiceChip(
                label: Text('${preset.$1} ${preset.$2}'),
                selected: settings.currencyCode == preset.$1,
                onSelected: (_) => _apply(preset.$1, preset.$2),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _code,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(labelText: 'Code'),
                onSubmitted: (_) => _apply(_code.text, _symbol.text),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: _symbol,
                decoration: const InputDecoration(labelText: 'Symbol'),
                onSubmitted: (_) => _apply(_code.text, _symbol.text),
              ),
            ),
          ],
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () => _apply(_code.text, _symbol.text),
            child: const Text('Save currency'),
          ),
        ),
      ],
    );
  }
}
