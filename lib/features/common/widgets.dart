import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/entry_kind.dart';
import '../../core/icons/category_icons.dart';
import '../../core/money/money.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/views.dart';
import '../../data/settings/settings_controller.dart';

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 36, color: scheme.onPrimaryContainer),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

class AnimatedMoney extends ConsumerWidget {
  const AnimatedMoney({
    super.key,
    required this.minor,
    this.style,
    this.income,
  });

  final int minor;
  final TextStyle? style;
  final bool? income;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: minor.toDouble()),
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) {
        final amount = value.round();
        final text = income == null
            ? formatMoney(
                amount,
                symbol: settings.currencySymbol,
                currencyCode: settings.currencyCode,
              )
            : formatSignedMoney(
                amount,
                symbol: settings.currencySymbol,
                currencyCode: settings.currencyCode,
                income: income!,
              );
        return Text(text, style: style);
      },
    );
  }
}

class MoneyText extends ConsumerWidget {
  const MoneyText({super.key, required this.minor, this.style, this.income});

  final int minor;
  final TextStyle? style;
  final bool? income;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final text = income == null
        ? formatMoney(
            minor,
            symbol: settings.currencySymbol,
            currencyCode: settings.currencyCode,
          )
        : formatSignedMoney(
            minor,
            symbol: settings.currencySymbol,
            currencyCode: settings.currencyCode,
            income: income!,
          );
    return Text(text, style: style);
  }
}

class PeriodSwitcher extends StatelessWidget {
  const PeriodSwitcher({
    super.key,
    required this.label,
    required this.onPrevious,
    required this.onNext,
  });

  final String label;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          tooltip: 'Previous',
          onPressed: onPrevious,
          icon: const Icon(Icons.chevron_left_rounded),
        ),
        Expanded(
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        IconButton(
          tooltip: 'Next',
          onPressed: onNext,
          icon: const Icon(Icons.chevron_right_rounded),
        ),
      ],
    );
  }
}

class CategoryAvatar extends StatelessWidget {
  const CategoryAvatar({
    super.key,
    required this.iconKey,
    required this.colorValue,
  });

  final String iconKey;
  final int colorValue;

  @override
  Widget build(BuildContext context) {
    final color = colorFromValue(colorValue);
    return CircleAvatar(
      backgroundColor: color.withValues(alpha: 0.16),
      foregroundColor: color,
      child: Icon(categoryIcon(iconKey)),
    );
  }
}

class TransactionTile extends ConsumerWidget {
  const TransactionTile({super.key, required this.item, this.onTap});

  final TransactionView item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final brightness = Theme.of(context).brightness;
    final income = item.kind == EntryKind.income;
    final color = income ? incomeColor(brightness) : expenseColor(brightness);
    final subtitle = item.note.trim().isEmpty ? null : item.note.trim();
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      leading: CategoryAvatar(
        iconKey: item.iconKey,
        colorValue: item.colorValue,
      ),
      title: Text(item.categoryName),
      subtitle: subtitle == null ? null : Text(subtitle, maxLines: 1),
      trailing: MoneyText(
        minor: item.amountMinor,
        income: income,
        style: Theme.of(context).textTheme.titleMedium
            ?.copyWith(color: color, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class AmountKeypad extends StatelessWidget {
  const AmountKeypad({
    super.key,
    required this.onDigit,
    required this.onBackspace,
  });

  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;

  @override
  Widget build(BuildContext context) {
    const keys = ['1', '2', '3', '4', '5', '6', '7', '8', '9', '.', '0', '⌫'];
    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 1.7,
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      children: [
        for (final key in keys)
          _KeypadButton(
            label: key,
            onTap: () => key == '⌫' ? onBackspace() : onDigit(key),
          ),
      ],
    );
  }
}

class _KeypadButton extends StatefulWidget {
  const _KeypadButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  State<_KeypadButton> createState() => _KeypadButtonState();
}

class _KeypadButtonState extends State<_KeypadButton> {
  var _pressed = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AnimatedScale(
      scale: _pressed ? 0.94 : 1,
      duration: const Duration(milliseconds: 90),
      child: Material(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onHighlightChanged: (value) => setState(() => _pressed = value),
          onTap: () {
            HapticFeedback.selectionClick();
            widget.onTap();
          },
          child: Center(
            child: Text(
              widget.label,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
          ),
        ),
      ),
    );
  }
}
