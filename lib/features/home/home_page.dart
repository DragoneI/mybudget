import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/i18n.dart';
import '../../core/models.dart';
import '../../core/providers.dart';
import '../../core/state.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../core/widgets/profile_avatar_button.dart';
import '../categories/categories_page.dart' show CategoryDetailPage;

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  TxType tab = TxType.expense;
  Period period = Period.values.first; // « Jour » au démarrage

  String _greetingForNow(WidgetRef ref) {
    final now = DateTime.now();
    return now.hour >= 19
        ? tr(ref, 'greeting_evening')
        : tr(ref, 'greeting_morning');
  }

  String _periodLabel(WidgetRef ref, Period p) {
    switch (p) {
      case Period.day:
        return tr(ref, 'period_day');
      case Period.week:
        return tr(ref, 'period_week');
      case Period.month:
        return tr(ref, 'period_month');
      case Period.year:
        return tr(ref, 'period_year');
    }
  }

  @override
  Widget build(BuildContext context) {
    final txs = ref.watch(txProvider);
    final categories = ref.watch(categoriesProvider);
    final cur = ref.watch(currencyProvider);
    final userName = ref.watch(userNameProvider).trim();

    final ov = overviewCents(
      categories: categories,
      txs: txs,
      isCurrentMonth: (d) => Period.month.includes(d),
    );

    final inPeriod = txs.where((t) => t.type == tab && period.includes(t.date)).toList();
    final byCat = <String, int>{};
    for (final t in inPeriod) {
      byCat[t.categoryId] = (byCat[t.categoryId] ?? 0) + t.amountCents;
    }
    final entries = byCat.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final total = inPeriod.fold<int>(0, (s, t) => s + t.amountCents) / 100.0;

    int sumOf(TxType type) => txs
        .where((t) => t.type == type && period.includes(t.date))
        .fold<int>(0, (s, t) => s + t.amountCents);
    final incomeCents = sumOf(TxType.income);
    final expenseCents = sumOf(TxType.expense);

    final monthByCat = <String, int>{};
    for (final t in txs.where((t) => t.type == TxType.expense && Period.month.includes(t.date))) {
      monthByCat[t.categoryId] = (monthByCat[t.categoryId] ?? 0) + t.amountCents;
    }

    final ratio = ov.ratio;
    final msg = ratio == null
        ? tr(ref, 'budget_set_hint')
        : ratio < .8
            ? tr(ref, 'budget_ok', params: {'pct': '${(ratio * 100).round()}'})
            : ratio < 1
                ? tr(ref, 'budget_warn')
                : tr(ref, 'budget_over');

    final greetingBase = _greetingForNow(ref);
    final greeting = userName.isEmpty ? greetingBase : '$greetingBase $userName';

    return HeaderScaffold(
      trailing: const ProfileAvatarButton(radius: 20),
      titleWidget: Text(
        greeting,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700),
      ),
      header: [
        SummaryHeader(
          leftLabel: tr(ref, 'total_balance'),
          leftValue: money(ov.balanceCents / 100.0, cur),
          rightLabel: tr(ref, 'month_expenses'),
          rightValue: money(-(ov.monthExpenseCents / 100.0), cur),
          progress: ratio,
          progressRight: ov.budgetCents == null ? null : money(ov.budgetCents! / 100.0, cur),
          message: msg,
        ),
      ],
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
        children: [
          AppSegmented<Period>(
            items: {for (final p in Period.values) p: _periodLabel(ref, p)},
            value: period,
            onChanged: (v) => setState(() => period = v),
          ),
          const SizedBox(height: 12),
          _BalanceCard(
            incomeCents: incomeCents,
            expenseCents: expenseCents,
            cur: cur,
            incomeLabel: tr(ref, 'income_plural'),
            expenseLabel: tr(ref, 'expense_plural'),
            profitLabel: tr(ref, 'profit'),
            deficitLabel: tr(ref, 'deficit'),
          ),
          const SizedBox(height: 12),
          AppSegmented<TxType>(
            items: {
              TxType.expense: tr(ref, 'expense_plural'),
              TxType.income: tr(ref, 'income_plural'),
            },
            value: tab,
            onChanged: (v) => setState(() => tab = v),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 230,
            child: Stack(
              alignment: Alignment.center,
              children: [
                PieChart(
                  PieChartData(
                    sectionsSpace: entries.length > 1 ? 3 : 0,
                    centerSpaceRadius: 74,
                    sections: entries.isEmpty
                        ? [PieChartSectionData(value: 1, color: context.muted.withValues(alpha: .2), radius: 24, showTitle: false)]
                        : [
                            for (final e in entries)
                              PieChartSectionData(
                                value: e.value / 100.0,
                                color: catByIdFrom(categories, e.key).color,
                                radius: 24,
                                showTitle: false,
                              ),
                          ],
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      tab == TxType.expense ? tr(ref, 'total_expenses') : tr(ref, 'total_income'),
                      style: TextStyle(color: context.muted, fontSize: 12),
                    ),
                    Text(money(total, cur), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          if (entries.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: Text(
                  tr(ref, 'no_tx_period'),
                  style: TextStyle(color: context.muted),
                ),
              ),
            ),
          for (final e in entries)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => CategoryDetailPage(catId: e.key)),
              ),
              child: _CategoryRow(
                cat: catByIdFrom(categories, e.key),
                amountCents: e.value,
                monthSpentCents: monthByCat[e.key] ?? 0,
                cur: cur,
              ),
            ),
        ],
      ),
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({
    required this.incomeCents,
    required this.expenseCents,
    required this.cur,
    required this.incomeLabel,
    required this.expenseLabel,
    required this.profitLabel,
    required this.deficitLabel,
  });

  final int incomeCents;
  final int expenseCents;
  final String cur;
  final String incomeLabel;
  final String expenseLabel;
  final String profitLabel;
  final String deficitLabel;

  @override
  Widget build(BuildContext context) {
    final net = incomeCents - expenseCents;
    final netColor = net >= 0 ? AppColors.income : AppColors.danger;

    Widget line(String label, String value, Color? color, {bool bold = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: TextStyle(color: bold ? null : context.muted, fontWeight: bold ? FontWeight.w700 : null)),
              Text(value, style: TextStyle(color: color, fontSize: bold ? 17 : 14, fontWeight: FontWeight.w700)),
            ],
          ),
        );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: context.isDark ? AppColors.navy : Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          line(incomeLabel, money(incomeCents / 100.0, cur), AppColors.income),
          line(expenseLabel, money(expenseCents / 100.0, cur), context.accent),
          const Divider(height: 14),
          line(net >= 0 ? profitLabel : deficitLabel, money(net / 100.0, cur, signed: true), netColor, bold: true),
        ],
      ),
    );
  }
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({
    required this.cat,
    required this.amountCents,
    required this.monthSpentCents,
    required this.cur,
  });

  final Category cat;
  final int amountCents;
  final int monthSpentCents;
  final String cur;

  @override
  Widget build(BuildContext context) {
    final limit = cat.monthlyLimitCents;
    final ratio = (cat.type == TxType.expense && limit != null && limit > 0)
        ? monthSpentCents / limit
        : null;
    final alertColor = ratio == null
        ? cat.color
        : ratio >= 1
            ? AppColors.danger
            : ratio >= .8
                ? AppColors.warn
                : cat.color;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          IconTile(icon: cat.icon, color: cat.color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(cat.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                    Text(money(amountCents / 100.0, cur), style: const TextStyle(fontWeight: FontWeight.w600)),
                  ],
                ),
                if (ratio != null) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: LinearProgressIndicator(
                          value: ratio.clamp(0.0, 1.0).toDouble(),
                          minHeight: 6,
                          borderRadius: BorderRadius.circular(3),
                          color: alertColor,
                          backgroundColor: context.muted.withValues(alpha: .15),
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (ratio >= .8) Icon(Icons.warning_amber_rounded, size: 14, color: alertColor),
                      Text(
                        '${(ratio * 100).round()}%',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: ratio >= .8 ? alertColor : context.muted,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}