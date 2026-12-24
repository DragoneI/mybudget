import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'models.dart';
import 'providers.dart';

final themeModeProvider = StateProvider<ThemeMode>((ref) => ThemeMode.system);
final currencyProvider = StateProvider<String>((ref) => 'MAD');
final onboardingDoneProvider = StateProvider<bool>((ref) => false);

final categoriesProvider = StateProvider<List<Category>>((ref) => defaultCategories);

class TxNotifier extends Notifier<List<Tx>> {
  @override
  List<Tx> build() => const [];

  int _byDateDesc(Tx a, Tx b) => b.date.compareTo(a.date);

  void setAll(List<Tx> list) => state = [...list]..sort(_byDateDesc);

  Future<void> add(Tx t) async {
    state = [t, ...state]..sort(_byDateDesc);
    await ref.read(budgetRepoProvider).upsertTx(t);
  }

  Future<void> update(Tx t) async {
    state = [for (final x in state) x.id == t.id ? t : x]..sort(_byDateDesc);
    await ref.read(budgetRepoProvider).upsertTx(t);
  }

  Future<void> remove(String id) async {
    state = state.where((t) => t.id != id).toList();
    await ref.read(budgetRepoProvider).deleteTx(id);
  }

  void clearAll() => state = const [];
}

final txProvider = NotifierProvider<TxNotifier, List<Tx>>(TxNotifier.new);

enum Period { day, week, month, year }

extension PeriodX on Period {
  String get label => switch (this) {
        Period.day => 'Jour',
        Period.week => 'Semaine',
        Period.month => 'Mois',
        Period.year => 'Année',
      };

  bool includes(DateTime d) {
    final n = DateTime.now();
    switch (this) {
      case Period.day:
        return d.year == n.year && d.month == n.month && d.day == n.day;
      case Period.week:
        final today = DateTime(n.year, n.month, n.day);
        final start = today.subtract(Duration(days: n.weekday - 1));
        return !d.isBefore(start) && d.isBefore(start.add(const Duration(days: 7)));
      case Period.month:
        return d.year == n.year && d.month == n.month;
      case Period.year:
        return d.year == n.year;
    }
  }
}

({int balanceCents, int monthExpenseCents, int? budgetCents, double? ratio}) overviewCents({
  required List<Category> categories,
  required List<Tx> txs,
  required bool Function(DateTime) isCurrentMonth,
}) {
  final balanceCents = txs.fold<int>(0, (sum, t) {
    if (t.type == TxType.income) return sum + t.amountCents;
    if (t.type == TxType.expense) return sum - t.amountCents;
    return sum;
  });

  final monthExpenseCents = txs
      .where((t) => t.type == TxType.expense && isCurrentMonth(t.date))
      .fold<int>(0, (sum, t) => sum + t.amountCents);

  final limitedCats = categories
      .where((c) => c.type == TxType.expense && c.monthlyLimitCents != null)
      .toList();

  if (limitedCats.isEmpty) {
    return (
      balanceCents: balanceCents,
      monthExpenseCents: monthExpenseCents,
      budgetCents: null,
      ratio: null,
    );
  }

  final budgetCents = limitedCats.fold<int>(0, (sum, c) => sum + c.monthlyLimitCents!);
  return (
    balanceCents: balanceCents,
    monthExpenseCents: monthExpenseCents,
    budgetCents: budgetCents,
    ratio: budgetCents == 0 ? 0.0 : monthExpenseCents / budgetCents,
  );
}