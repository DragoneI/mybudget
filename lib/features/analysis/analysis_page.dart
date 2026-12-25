import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/i18n.dart';
import '../../core/models.dart';
import '../../core/state.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';

class AnalysisPage extends ConsumerWidget {
  const AnalysisPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final txs = ref.watch(txProvider);
    final categories = ref.watch(categoriesProvider);
    final cur = ref.watch(currencyProvider);
    final appLocale = ref.watch(localeProvider);
    final now = DateTime.now();

    final months = [for (var i = 5; i >= 0; i--) DateTime(now.year, now.month - i, 1)];
    double sumMonth(DateTime m, TxType type) =>
        txs
            .where((t) => t.type == type && t.date.year == m.year && t.date.month == m.month)
            .fold<int>(0, (s, t) => s + t.amountCents) /
        100.0;
    final inc = [for (final m in months) sumMonth(m, TxType.income)];
    final exp = [for (final m in months) sumMonth(m, TxType.expense)];
    final totalInc = inc.fold<double>(0, (a, b) => a + b);
    final totalExp = exp.fold<double>(0, (a, b) => a + b);
    final maxY = max(1000.0, [...inc, ...exp].reduce(max)) * 1.15;

    final start = months.first;
    final byCat = <String, int>{};
    for (final t in txs.where((t) => t.type == TxType.expense && !t.date.isBefore(start))) {
      byCat[t.categoryId] = (byCat[t.categoryId] ?? 0) + t.amountCents;
    }
    final top = byCat.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final topMax = top.isEmpty ? 1.0 : (top.first.value / 100.0);
    String compact(double v) => v >= 1000 ? '${(v / 1000).toStringAsFixed(0)}k' : v.toStringAsFixed(0);

    final ratio = totalInc == 0 ? 0.0 : totalExp / totalInc;

    return HeaderScaffold(
      title: tr(ref, 'analysis'),
      header: [
        SummaryHeader(
          leftLabel: tr(ref, 'income_6m'),
          leftValue: money(totalInc, cur),
          rightLabel: tr(ref, 'expenses_6m'),
          rightValue: money(-totalExp, cur),
          progress: ratio,
          progressRight: money(totalInc, cur),
          message: tr(ref, 'pct_income_spent', params: {'pct': '${(ratio * 100).round()}'}),
        ),
      ],
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(12, 16, 16, 12),
            decoration: BoxDecoration(color: context.fieldColor, borderRadius: BorderRadius.circular(24)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 8, bottom: 12),
                  child: Text(tr(ref, 'income_vs_expenses'), style: const TextStyle(fontWeight: FontWeight.w600)),
                ),
                SizedBox(
                  height: 220,
                  child: BarChart(
                    BarChartData(
                      maxY: maxY,
                      alignment: BarChartAlignment.spaceAround,
                      borderData: FlBorderData(show: false),
                      gridData: FlGridData(
                        drawVerticalLine: false,
                        horizontalInterval: maxY / 4,
                        getDrawingHorizontalLine: (_) => FlLine(color: context.muted.withValues(alpha: .15), strokeWidth: 1),
                      ),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(),
                        rightTitles: const AxisTitles(),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 36,
                            interval: maxY / 4,
                            getTitlesWidget: (v, meta) => SideTitleWidget(
                              axisSide: meta.axisSide,
                              child: Text(compact(v), style: TextStyle(fontSize: 10, color: context.muted)),
                            ),
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 28,
                            getTitlesWidget: (v, meta) => SideTitleWidget(
                              axisSide: meta.axisSide,
                              space: 6,
                              child: Text(
                                localizedMonthShort(months[v.toInt()].month, appLocale),
                                style: TextStyle(fontSize: 10, color: context.muted),
                              ),
                            ),
                          ),
                        ),
                      ),
                      barTouchData: BarTouchData(enabled: true),
                      barGroups: [
                        for (var i = 0; i < months.length; i++)
                          BarChartGroupData(
                            x: i,
                            barsSpace: 4,
                            barRods: [
                              BarChartRodData(toY: inc[i], color: AppColors.sky, width: 10, borderRadius: BorderRadius.circular(4)),
                              BarChartRodData(toY: exp[i], color: AppColors.blue, width: 10, borderRadius: BorderRadius.circular(4)),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _legend(AppColors.sky, tr(ref, 'income_plural'), context),
                    const SizedBox(width: 20),
                    _legend(AppColors.blue, tr(ref, 'expense_plural'), context),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text(tr(ref, 'top_categories'), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
          const SizedBox(height: 8),
          for (final e in top.take(5))
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  IconTile(icon: catByIdFrom(categories, e.key).icon, color: catByIdFrom(categories, e.key).color, size: 40),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              catByIdFrom(categories, e.key).localizedName(appLocale),
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            Text(money(e.value / 100.0, cur), style: const TextStyle(fontWeight: FontWeight.w600)),
                          ],
                        ),
                        const SizedBox(height: 6),
                        LinearProgressIndicator(
                          value: e.value / topMax,
                          minHeight: 6,
                          borderRadius: BorderRadius.circular(3),
                          color: catByIdFrom(categories, e.key).color,
                          backgroundColor: context.muted.withValues(alpha: .15),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _legend(Color c, String label, BuildContext context) => Row(children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(label, style: TextStyle(fontSize: 12, color: context.muted)),
      ]);
}