import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/i18n.dart';
import '../../core/models.dart';
import '../../core/state.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../add/add_transaction_sheet.dart';

class TransactionsPage extends ConsumerStatefulWidget {
  const TransactionsPage({super.key});

  @override
  ConsumerState<TransactionsPage> createState() => _TransactionsPageState();
}

class _TransactionsPageState extends ConsumerState<TransactionsPage> {
  String query = '';
  String? catFilter;

  @override
  Widget build(BuildContext context) {
    final categories = ref.watch(categoriesProvider);
    final cur = ref.watch(currencyProvider);
    final appLocale = ref.watch(localeProvider);
    final q = query.trim().toLowerCase().replaceAll(',', '.');

    final list = ref.watch(txProvider).where((t) {
      if (catFilter != null && t.categoryId != catFilter) return false;
      if (q.isEmpty) return true;
      final cat = catByIdFrom(categories, t.categoryId);
      return t.note.toLowerCase().contains(q) ||
          cat.name.toLowerCase().contains(q) ||
          cat.localizedName(appLocale).toLowerCase().contains(q) ||
          t.amount.toStringAsFixed(2).contains(q);
    }).toList();

    final groups = <DateTime, List<Tx>>{};
    for (final t in list) {
      groups.putIfAbsent(DateTime(t.date.year, t.date.month, t.date.day), () => []).add(t);
    }
    final days = groups.keys.toList()..sort((a, b) => b.compareTo(a));

    return HeaderScaffold(
      title: tr(ref, 'history'),
      header: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: TextField(
            onChanged: (v) => setState(() => query = v),
            style: const TextStyle(color: AppColors.navy),
            decoration: InputDecoration(
              hintText: tr(ref, 'search_hint'),
              hintStyle: const TextStyle(color: Colors.black45, fontSize: 14),
              prefixIcon: const Icon(Icons.search_rounded, color: Colors.black45),
              isDense: true,
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
            ),
          ),
        ),
      ],
      body: Column(
        children: [
          SizedBox(
            height: 56,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              children: [
                _chip(tr(ref, 'all'), null),
                for (final c in categories) _chip(c.localizedName(appLocale), c.id),
              ],
            ),
          ),
          Expanded(
            child: list.isEmpty
                ? Center(child: Text(tr(ref, 'no_tx_found'), style: TextStyle(color: context.muted)))
                : ListView(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                    children: [
                      for (final d in days) ...[
                        Padding(
                          padding: const EdgeInsets.only(top: 14, bottom: 4),
                          child: Text(
                            localizedDay(d, appLocale),
                            style: TextStyle(color: context.muted, fontWeight: FontWeight.w600),
                          ),
                        ),
                        for (final t in groups[d]!) _dismissible(t, cur),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String label, String? id) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: catFilter == id,
        showCheckmark: false,
        onSelected: (_) => setState(() => catFilter = id),
      ),
    );
  }

  Widget _dismissible(Tx t, String cur) {
    return Dismissible(
      key: ValueKey(t.id),
      background: _swipeBg(Alignment.centerLeft, AppColors.blue, Icons.edit_rounded),
      secondaryBackground: _swipeBg(Alignment.centerRight, AppColors.danger, Icons.delete_rounded),
      confirmDismiss: (dir) async {
        if (dir == DismissDirection.startToEnd) {
          showAddTransactionSheet(context, initial: t); // glisser vers la droite = modifier
          return false;
        }
        return true; // glisser vers la gauche = supprimer
      },
      onDismissed: (_) {
        final notifier = ref.read(txProvider.notifier);
        notifier.remove(t.id);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(tr(ref, 'tx_deleted')),
            action: SnackBarAction(
              label: tr(ref, 'undo'),
              onPressed: () => notifier.add(t),
            ),
          ),
        );
      },
      child: TxTile(tx: t, cur: cur),
    );
  }

  Widget _swipeBg(Alignment align, Color color, IconData icon) {
    return Container(
      color: color,
      alignment: align,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Icon(icon, color: Colors.white),
    );
  }
}