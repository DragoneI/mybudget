import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'format.dart';
import 'i18n.dart';
import 'models.dart';
import 'providers.dart';
import 'state.dart';
import 'theme.dart';

/// Jauge d'un plafond mensuel, à la couleur de la catégorie, avec une phrase claire.
class BudgetGauge extends StatelessWidget {
  const BudgetGauge({
    super.key,
    required this.cat,
    required this.spentCents,
    required this.cur,
    required this.lang,
  });

  final Category cat;
  final int spentCents;
  final String cur;
  final AppLocale lang;

  @override
  Widget build(BuildContext context) {
    final limit = cat.monthlyLimitCents!;
    final ratio = spentCents / limit;
    final over = spentCents > limit;
    final key = over
        ? 'budget_cat_over'
        : ratio >= .8
            ? 'budget_cat_near'
            : 'budget_cat_left';
    final message = trFor(lang, key, params: {
      'name': cat.localizedName(lang),
      'amount': money((spentCents - limit).abs() / 100.0, cur),
    });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(cat.icon, color: cat.color, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                cat.localizedName(lang),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            Text(
              '${(ratio * 100).round()}%',
              style: TextStyle(color: cat.color, fontWeight: FontWeight.w700),
            ),
          ],
        ),
        const SizedBox(height: 8),
        LinearProgressIndicator(
          value: ratio.clamp(0.0, 1.0).toDouble(),
          minHeight: 8,
          borderRadius: BorderRadius.circular(4),
          color: cat.color,
          backgroundColor: cat.color.withValues(alpha: .18),
        ),
        const SizedBox(height: 6),
        Text(
          '${money(spentCents / 100.0, cur)} / ${money(limit / 100.0, cur)}',
          style: TextStyle(color: context.muted, fontSize: 12),
        ),
        const SizedBox(height: 2),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (ratio >= .8) ...[
              Icon(Icons.warning_amber_rounded, size: 16, color: cat.color),
              const SizedBox(width: 4),
            ],
            Expanded(
              child: Text(
                message,
                style: TextStyle(fontSize: 13, fontWeight: over ? FontWeight.w700 : FontWeight.w500),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Carte blanche (ou bleu nuit en mode sombre) qui entoure les jauges.
class BudgetCard extends StatelessWidget {
  const BudgetCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: context.isDark ? AppColors.navy : Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: child,
      );
}

/// Helper réutilisable pour modifier ou supprimer une transaction depuis n'importe quel écran.
Future<void> openTxActionsSheet(
  BuildContext context,
  WidgetRef ref,
  Tx tx,
  String cur, {
  VoidCallback? onChanged,
}) async {
  final appLocale = ref.read(localeProvider);
  final editLabel = trFor(appLocale, 'edit_limit') == 'edit_limit' ? 'Edit' : 'Edit';

  final action = await showModalBottomSheet<String>(
    context: context,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.edit_rounded),
            title: Text(editLabel),
            onTap: () => Navigator.of(ctx).pop('edit'),
          ),
          ListTile(
            leading: const Icon(Icons.delete_outline_rounded, color: AppColors.danger),
            title: Text(trFor(appLocale, 'delete'), style: const TextStyle(color: AppColors.danger)),
            onTap: () => Navigator.of(ctx).pop('delete'),
          ),
        ],
      ),
    ),
  );

  if (!context.mounted || action == null) return;

  if (action == 'delete') {
    await _deleteTx(context, ref, tx, appLocale, onChanged: onChanged);
  } else if (action == 'edit') {
    await _editTx(context, ref, tx, cur, appLocale, onChanged: onChanged);
  }
}

Future<void> _deleteTx(
  BuildContext context,
  WidgetRef ref,
  Tx tx,
  AppLocale appLocale, {
  VoidCallback? onChanged,
}) async {
  final repo = ref.read(budgetRepoProvider);
  final txNotifier = ref.read(txProvider.notifier);
  final previous = List<Tx>.from(ref.read(txProvider));

  await repo.deleteTx(tx.id);
  if (!context.mounted) return;

  txNotifier.setAll([
    for (final t in previous)
      if (t.id != tx.id) t,
  ]);
  onChanged?.call();

  final messenger = ScaffoldMessenger.of(context);
  messenger.removeCurrentSnackBar();
  final controller = messenger.showSnackBar(
    SnackBar(
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 4),
      content: Text(trFor(appLocale, 'tx_deleted')),
      action: SnackBarAction(
        label: trFor(appLocale, 'undo'),
        onPressed: () async {
          messenger.removeCurrentSnackBar();
          await repo.upsertTx(tx);
          txNotifier.setAll(previous);
          onChanged?.call();
        },
      ),
    ),
  );

  Future<void>.delayed(const Duration(seconds: 4), () {
    try {
      controller.close();
    } catch (_) {}
  });
}

Future<void> _editTx(
  BuildContext context,
  WidgetRef ref,
  Tx tx,
  String cur,
  AppLocale appLocale, {
  VoidCallback? onChanged,
}) async {
  final amountCtrl = TextEditingController(text: plainNum(tx.amountCents / 100.0));
  final noteCtrl = TextEditingController(text: tx.note);

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(trFor(appLocale, tx.type == TxType.income ? 'income' : 'expense')),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: amountCtrl,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              hintText: '0.00',
              suffixText: cur,
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: noteCtrl,
            decoration: InputDecoration(hintText: trFor(appLocale, 'note_hint')),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(trFor(appLocale, 'cancel')),
        ),
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(trFor(appLocale, 'save')),
        ),
      ],
    ),
  );

  final rawAmount = amountCtrl.text.trim().replaceAll(',', '.');
  final rawNote = noteCtrl.text.trim();
  amountCtrl.dispose();
  noteCtrl.dispose();

  if (confirmed != true || !context.mounted) return;

  final parsed = double.tryParse(rawAmount);
  if (parsed == null || parsed <= 0) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(trFor(appLocale, 'invalid_amount'))),
    );
    return;
  }

  final updated = Tx(
    id: tx.id,
    amountCents: eurosToCents(double.parse(parsed.toStringAsFixed(2))),
    type: tx.type,
    categoryId: tx.categoryId,
    date: tx.date,
    note: rawNote,
  );

  await ref.read(budgetRepoProvider).upsertTx(updated);
  if (!context.mounted) return;

  final current = ref.read(txProvider);
  ref.read(txProvider.notifier).setAll([
    for (final t in current)
      if (t.id == tx.id) updated else t,
  ]);
  onChanged?.call();
}
