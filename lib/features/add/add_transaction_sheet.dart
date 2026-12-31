import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/ads/ad_service.dart';
import '../../core/format.dart';
import '../../core/i18n.dart';
import '../../core/models.dart';
import '../../core/notifications/reminder_service.dart';
import '../../core/state.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';

Future<void> showAddTransactionSheet(BuildContext context, {Tx? initial}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: context.sheetColor,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
    builder: (_) => AddTransactionSheet(initial: initial),
  );
}

class AddTransactionSheet extends ConsumerStatefulWidget {
  const AddTransactionSheet({super.key, this.initial});
  final Tx? initial;

  @override
  ConsumerState<AddTransactionSheet> createState() => _AddTransactionSheetState();
}

class _AddTransactionSheetState extends ConsumerState<AddTransactionSheet> {
  late TxType type;
  late String expr;
  late String catId;
  late DateTime date;
  final note = TextEditingController();
  String? error;

  @override
  void initState() {
    super.initState();
    final i = widget.initial;
    final allCats = ref.read(categoriesProvider);

    type = i?.type ?? TxType.expense;
    expr = i == null ? '' : plainNum(i.amount);
    catId = i?.categoryId ?? allCats.firstWhere((c) => c.type == type).id;
    date = i?.date ?? DateTime.now();
    note.text = i?.note ?? '';
  }

  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  String _dayLabel(AppLocale lang) {
    final now = DateTime.now();
    if (DateUtils.isSameDay(date, now)) return trFor(lang, 'today');
    if (DateUtils.isSameDay(date, DateTime(now.year, now.month, now.day - 1))) return trFor(lang, 'yesterday');
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(date.day)}/${two(date.month)}/${date.year}';
  }

  void _press(String k) {
    setState(() {
      error = null;
      if (k == '⌫') {
        if (expr.isNotEmpty) expr = expr.substring(0, expr.length - 1);
        return;
      }
      if (k == '.') {
        if (expr.contains('.')) return;
        if (expr.isEmpty) expr = '0';
      } else if (expr.contains('.') && expr.split('.')[1].length >= 2) {
        return;
      }
      expr += k;
    });
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (d != null && mounted) setState(() => date = d);
  }

  void _submit() {
    final text = expr.endsWith('.') ? expr.substring(0, expr.length - 1) : expr;
    final v = double.tryParse(text);
    if (v == null || v <= 0) {
      setState(() => error = 'invalid_amount');
      return;
    }
    final amountCents = eurosToCents(double.parse(v.toStringAsFixed(2)));
    final tx = Tx(
      id: widget.initial?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
      amountCents: amountCents,
      type: type,
      categoryId: catId,
      date: date,
      note: note.text.trim(),
    );

    final notifier = ref.read(txProvider.notifier);
    final messenger = ScaffoldMessenger.of(context);
    // Total du mois de la catégorie avant l'enregistrement.
    final monthTxs = ref
        .read(txProvider)
        .where((t) => t.type == TxType.expense && t.categoryId == catId && Period.month.includes(t.date))
        .toList();
    final beforeCents = monthTxs.fold<int>(0, (s, t) => s + t.amountCents);
    final afterCents = monthTxs.where((t) => t.id != tx.id).fold<int>(0, (s, t) => s + t.amountCents) +
        (Period.month.includes(date) ? amountCents : 0);

    final isEdit = widget.initial != null;
    isEdit ? notifier.update(tx) : notifier.add(tx);

    final lang = ref.read(localeProvider);
    final cat = catByIdFrom(ref.read(categoriesProvider), catId);
    final limitCents = cat.monthlyLimitCents;
    if (type == TxType.expense && limitCents != null && limitCents > 0) {
      final spentCents = ref
          .read(txProvider)
          .where((t) => t.type == TxType.expense && t.categoryId == catId && Period.month.includes(t.date))
          .fold<int>(0, (s, t) => s + t.amountCents);
      final ratio = spentCents / limitCents;
      if (ratio >= 1) {
        messenger.showSnackBar(
          SnackBar(content: Text('⚠️ ${trFor(lang, 'limit_over', params: {'name': categoryLabel(lang, cat.name), 'pct': '${(ratio * 100).round()}'})}')),
        );
      } else if (ratio >= .8) {
        messenger.showSnackBar(
          SnackBar(content: Text(trFor(lang, 'limit_reached', params: {'name': categoryLabel(lang, cat.name), 'pct': '${(ratio * 100).round()}'}))),
        );
      }
    }
    if (type == TxType.expense && limitCents != null) {
      ReminderService.instance
          .notifyBudgetThreshold(
            categoryId: cat.id,
            categoryName: categoryLabel(lang, cat.name),
            beforeCents: beforeCents,
            afterCents: afterCents,
            limitCents: limitCents,
            currency: ref.read(currencyProvider),
            lang: lang,
          )
          .catchError((Object e) => debugPrint('Alerte budget : $e'));
    }
    Navigator.of(context).pop();
    AdService.instance.maybeShowInterstitialAfterAction(skip: isEdit);
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(localeProvider);
    final cur = ref.watch(currencyProvider);
    final cats = ref.watch(categoriesProvider).where((c) => c.type == type).toList();

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        14,
        20,
        16 + MediaQuery.viewInsetsOf(context).bottom + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(color: context.muted.withValues(alpha: .4), borderRadius: BorderRadius.circular(2)),
            ),
          ),
          const SizedBox(height: 12),
          AppSegmented<TxType>(
            items: {TxType.expense: trFor(lang, 'expense'), TxType.income: trFor(lang, 'income')},
            value: type,
            onChanged: (t) => setState(() {
              type = t;
              final available = ref.read(categoriesProvider).where((c) => c.type == t).toList();
              if (available.isNotEmpty) catId = available.first.id;
            }),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(expr.isEmpty ? '0' : expr, style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w700)),
                ),
              ),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(cur, style: TextStyle(color: context.muted, fontWeight: FontWeight.w600)),
              ),
            ],
          ),
          SizedBox(
            height: 20,
            child: Align(
              alignment: Alignment.centerRight,
              child: error != null
                  ? Text(trFor(lang, error!), style: const TextStyle(color: AppColors.danger, fontSize: 12))
                  : null,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 8,
            children: [
              for (final c in cats)
                GestureDetector(
                  onTap: () => setState(() => catId = c.id),
                  child: SizedBox(
                    width: 66,
                    child: Column(
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          width: 50,
                          height: 50,
                          decoration: BoxDecoration(
                            color: catId == c.id ? c.color : c.color.withValues(alpha: .16),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Icon(c.icon, color: catId == c.id ? Colors.white : c.color),
                        ),
                        const SizedBox(height: 4),
                        Text(categoryLabel(lang, c.name), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              ActionChip(
                avatar: const Icon(Icons.calendar_today_rounded, size: 16),
                label: Text(_dayLabel(lang)),
                onPressed: _pickDate,
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: note,
            decoration: InputDecoration(
              hintText: trFor(lang, 'note_hint'),
              isDense: true,
              filled: true,
              fillColor: context.fieldColor,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 10),
          Directionality(
            textDirection: TextDirection.ltr, // le pavé reste 7-8-9 en arabe
            child: GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 2.5,
              children: [for (final k in const ['7', '8', '9', '4', '5', '6', '1', '2', '3', '.', '0', '⌫']) _key(k)],
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: context.strong,
                foregroundColor: Colors.white,
                shape: const StadiumBorder(),
              ),
              onPressed: _submit,
              child: Text(
                trFor(lang, widget.initial == null ? 'add' : 'save'),
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _key(String k) {
    return Material(
      color: context.fieldColor,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _press(k),
        child: Center(
          child: k == '⌫'
              ? Icon(Icons.backspace_outlined, color: context.ink)
              : Text(k, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: context.ink)),
        ),
      ),
    );
  }
}
