import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/entry_kind.dart';
import '../../core/icons/category_icons.dart';
import '../../core/insights/insight_math.dart';
import '../../core/period/period.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/motion.dart';
import '../../data/models/views.dart';
import '../../data/settings/settings_controller.dart';
import '../../providers.dart';
import '../common/widgets.dart';

class InsightsScreen extends ConsumerWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cursor = ref.watch(insightCursorProvider);
    final settings = ref.watch(settingsProvider);
    final period = ref.watch(insightPeriodProvider);
    final transactions = ref.watch(
      activityProvider((
        kind: null,
        from: isoDate(period.start),
        to: isoDate(period.end),
        search: '',
      )),
    );
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Insights')),
      body: transactions.when(
        data: (items) {
          final entries = [
            for (final item in items)
              InsightEntry(
                occurredOn: item.occurredOn,
                kind: item.kind,
                amountMinor: item.amountMinor,
                categoryName: item.categoryName,
                colorValue: item.colorValue,
              ),
          ];
          final buckets = buildBuckets(
            range: cursor.range,
            period: period,
            entries: entries,
          );
          final slices = expenseSlices(entries);
          final income = sumKind(items, EntryKind.income);
          final expense = sumKind(items, EntryKind.expense);
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
            children: [
              SegmentedButton<InsightRange>(
                segments: const [
                  ButtonSegment(value: InsightRange.week, label: Text('Week')),
                  ButtonSegment(
                    value: InsightRange.month,
                    label: Text('Month'),
                  ),
                  ButtonSegment(value: InsightRange.year, label: Text('Year')),
                ],
                selected: {cursor.range},
                onSelectionChanged: (value) {
                  ref
                      .read(insightCursorProvider.notifier)
                      .setRange(value.first);
                },
              ),
              PeriodSwitcher(
                label: formatPeriodLabel(
                  period,
                  cursor.range,
                  settings.monthStartDay,
                ),
                onPrevious: () =>
                    ref.read(insightCursorProvider.notifier).shift(-1),
                onNext: () => ref.read(insightCursorProvider.notifier).shift(1),
              ),
              Row(
                children: [
                  Expanded(
                    child: _Total(label: 'Income', minor: income, income: true),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _Total(
                      label: 'Expense',
                      minor: expense,
                      income: false,
                    ),
                  ),
                ],
              ).entrance(),
              const SizedBox(height: 12),
              if (slices.isEmpty)
                const Card(
                  child: SizedBox(
                    height: 220,
                    child: EmptyState(
                      icon: Icons.pie_chart_rounded,
                      title: 'No spending in this period',
                      message: 'Expenses will appear as a chart here.',
                    ),
                  ),
                )
              else
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: SizedBox(
                      height: 220,
                      child: PieChart(
                        PieChartData(
                          sectionsSpace: 3,
                          centerSpaceRadius: 52,
                          startDegreeOffset: -90,
                          sections: [
                            for (final slice in slices)
                              PieChartSectionData(
                                value: slice.amountMinor.toDouble(),
                                color: colorFromValue(slice.colorValue),
                                radius: 48,
                                showTitle: false,
                              ),
                          ],
                        ),
                        duration: const Duration(milliseconds: 450),
                      ),
                    ),
                  ),
                ).entrance(index: 1),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 16, 8, 8),
                  child: SizedBox(
                    height: 220,
                    child: items.isEmpty
                        ? const EmptyState(
                            icon: Icons.bar_chart_rounded,
                            title: 'No activity',
                            message: 'Income and expenses show up as bars.',
                          )
                        : _Bars(buckets: buckets),
                  ),
                ),
              ).entrance(index: 2),
              const SizedBox(height: 16),
              Text(
                'Spending by category',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              if (slices.isEmpty)
                Text(
                  'Nothing to rank yet.',
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: scheme.onSurfaceVariant),
                )
              else
                Card(
                  child: Column(
                    children: [
                      for (final slice in slices)
                        _RankRow(slice: slice, total: expense),
                    ],
                  ),
                ).entrance(index: 3),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => EmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Could not load insights',
          message: '$error',
        ),
      ),
    );
  }
}

class _Total extends StatelessWidget {
  const _Total({
    required this.label,
    required this.minor,
    required this.income,
  });

  final String label;
  final int minor;
  final bool income;

  @override
  Widget build(BuildContext context) {
    final color = income
        ? incomeColor(Theme.of(context).brightness)
        : expenseColor(Theme.of(context).brightness);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(color: color, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            MoneyText(
              minor: minor,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}

class _Bars extends StatelessWidget {
  const _Bars({required this.buckets});

  final List<MoneyBucket> buckets;

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final scheme = Theme.of(context).colorScheme;
    var maxMinor = 0;
    for (final bucket in buckets) {
      maxMinor = math.max(
        maxMinor,
        math.max(bucket.incomeMinor, bucket.expenseMinor),
      );
    }
    final maxY = math.max(1.0, maxMinor / 100 * 1.2);
    return BarChart(
      BarChartData(
        maxY: maxY,
        minY: 0,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: maxY / 4,
          getDrawingHorizontalLine: (value) =>
              FlLine(color: scheme.outlineVariant, strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        barTouchData: BarTouchData(enabled: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 36,
              getTitlesWidget: (value, meta) {
                if (value == 0 || value >= meta.max) {
                  return const SizedBox.shrink();
                }
                return Text(
                  _compact(value),
                  style: const TextStyle(fontSize: 10),
                );
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              getTitlesWidget: (value, meta) {
                final index = value.round();
                if (index < 0 || index >= buckets.length) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    buckets[index].label,
                    style: const TextStyle(fontSize: 10),
                  ),
                );
              },
            ),
          ),
        ),
        barGroups: [
          for (var index = 0; index < buckets.length; index++)
            BarChartGroupData(
              x: index,
              barsSpace: 3,
              barRods: [
                BarChartRodData(
                  toY: buckets[index].incomeMinor / 100,
                  color: incomeColor(brightness),
                  width: 7,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(6),
                  ),
                ),
                BarChartRodData(
                  toY: buckets[index].expenseMinor / 100,
                  color: expenseColor(brightness),
                  width: 7,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(6),
                  ),
                ),
              ],
            ),
        ],
      ),
      duration: const Duration(milliseconds: 450),
    );
  }
}

class _RankRow extends StatelessWidget {
  const _RankRow({required this.slice, required this.total});

  final CategorySpend slice;
  final int total;

  @override
  Widget build(BuildContext context) {
    final fraction = total == 0 ? 0.0 : slice.amountMinor / total;
    final color = colorFromValue(slice.colorValue);
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: color.withValues(alpha: 0.16),
        child: Text(
          '${(fraction * 100).round()}%',
          style: TextStyle(
            color: color,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      title: Text(slice.name),
      subtitle: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: fraction.clamp(0, 1).toDouble()),
        duration: const Duration(milliseconds: 450),
        builder: (context, value, _) {
          return LinearProgressIndicator(
            value: value,
            color: color,
            backgroundColor: color.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(99),
          );
        },
      ),
      trailing: MoneyText(minor: slice.amountMinor),
    );
  }
}

String _compact(double major) {
  if (major >= 100000) return '${(major / 100000).toStringAsFixed(1)}L';
  if (major >= 1000) {
    return '${(major / 1000).toStringAsFixed(major >= 10000 ? 0 : 1)}k';
  }
  return major.round().toString();
}
