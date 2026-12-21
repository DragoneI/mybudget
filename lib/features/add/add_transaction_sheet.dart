import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/models.dart';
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

/// Évalue une expression simple (+ - × ÷) avec priorité des opérateurs.
double? evalExpr(String raw) {
  var s = raw.trim();
  while (s.isNotEmpty && '+-×÷'.contains(s[s.length - 1])) {
    s = s.substring(0, s.length - 1);
  }
  if (s.isEmpty) return null;
  final nums = <double>[];
  final ops = <String>[];
  var cur = '';
  for (var i = 0; i < s.length; i++) {
    final ch = s[i];
    if ('+-×÷'.contains(ch) && !(ch == '-' && cur.isEmpty)) {
      final n = double.tryParse(cur);
      if (n == null) return null;
      nums.add(n);
      ops.add(ch);
      cur = '';
    } else {
      cur += ch;
    }
  }
  final last = double.tryParse(cur);
  if (last == null) return null;
  nums.add(last);

  for (var i = 0; i < ops.length;) {
    if (ops[i] == '×' || ops[i] == '÷') {
      if (ops[i] == '÷' && nums[i + 1] == 0) return null;
      nums[i] = ops[i] == '×' ? nums[i] * nums[i + 1] : nums[i] / nums[i + 1];
      nums.removeAt(i + 1);
      ops.removeAt(i);
    } else {
      i++;
    }
  }
  var r = nums.first;
  for (var i = 0; i < ops.length; i++) {
    r = ops[i] == '+' ? r + nums[i + 1] : r - nums[i + 1];
  }
  return r;
}

class AddTransactionSheet extends ConsumerStatefulWidget {
  const AddTransactionSheet({super.key, this.initial});
  final Tx? initial;

  @override
  ConsumerState<AddTransactionSheet> createState() => _AddTransactionSheetState();
}

class _AddTransactionSheetState extends ConsumerState<AddTransactionSheet> {
  static const _ops = '+-×÷';
  static final _opRegex = RegExp(r'[+\-×÷]');

  late TxType type;
  late String expr;
  late String catId;
  late String accId;
  late DateTime date;
  final note = TextEditingController();
  String? error;

  @override
  void initState() {
    super.initState();
    final i = widget.initial;
    final allCats = ref.read(categoriesProvider);
    final allAccs = ref.read(accountsProvider);

    type = (i?.type == TxType.transfer ? TxType.expense : i?.type) ?? TxType.expense;
    expr = i == null ? '' : plainNum(i.amount);
    catId = i?.categoryId ?? allCats.firstWhere((c) => c.type == type).id;
    accId = i?.accountId ?? allAccs.first.id;
    date = i?.date ?? DateTime.now();
    note.text = i?.note ?? '';
  }

  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  bool get _hasOp => _opRegex.hasMatch(expr);

  void _press(String k) {
    setState(() {
      error = null;
      if (k == '⌫') {
        if (expr.isNotEmpty) expr = expr.substring(0, expr.length - 1);
        return;
      }
      if (_ops.contains(k)) {
        if (expr.isEmpty) return;
        expr = _ops.contains(expr[expr.length - 1]) ? expr.substring(0, expr.length - 1) + k : expr + k;
        return;
      }
      final lastNum = expr.split(_opRegex).last;
      if (k == '.') {
        if (lastNum.contains('.')) return;
        if (lastNum.isEmpty) expr += '0';
      } else if (lastNum.contains('.') && lastNum.split('.')[1].length >= 2) {
        return;
      }
      expr += k;
    });
  }

  void _equals() {
    final r = evalExpr(expr);
    if (r == null) {
      setState(() => error = 'Calcul invalide');
      return;
    }
    setState(() => expr = plainNum(r));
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
    final v = evalExpr(expr);
    if (v == null || v <= 0) {
      setState(() => error = 'Entrez un montant valide');
      return;
    }
    final amountCents = eurosToCents(double.parse(v.toStringAsFixed(2)));
    final tx = Tx(
      id: widget.initial?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
      amountCents: amountCents,
      type: type,
      categoryId: catId,
      accountId: accId,
      date: date,
      note: note.text.trim(),
    );

    final notifier = ref.read(txProvider.notifier);
    final messenger = ScaffoldMessenger.of(context);
    widget.initial == null ? notifier.add(tx) : notifier.update(tx);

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
          SnackBar(content: Text('⚠️ Plafond « ${cat.name} » dépassé (${(ratio * 100).round()}%)')),
        );
      } else if (ratio >= .8) {
        messenger.showSnackBar(
          SnackBar(content: Text('Plafond « ${cat.name} » atteint à ${(ratio * 100).round()}%')),
        );
      }
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final cur = ref.watch(currencyProvider);
    final cats = ref.watch(categoriesProvider).where((c) => c.type == type).toList();
    final accs = ref.watch(accountsProvider);
    final preview = _hasOp ? evalExpr(expr) : null;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 14, 20, 16 + MediaQuery.of(context).viewInsets.bottom),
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
            items: const {TxType.expense: 'Dépense', TxType.income: 'Revenu'},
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
                  ? Text(error!, style: const TextStyle(color: AppColors.danger, fontSize: 12))
                  : preview != null
                      ? Text('= ${plainNum(preview)}', style: TextStyle(color: context.muted, fontSize: 13))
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
                        Text(c.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11)),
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
              for (final a in accs)
                ChoiceChip(
                  label: Text(a.name),
                  selected: accId == a.id,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => accId = a.id),
                ),
              ActionChip(
                avatar: const Icon(Icons.calendar_today_rounded, size: 16),
                label: Text(frDay(date)),
                onPressed: _pickDate,
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: note,
            decoration: InputDecoration(
              hintText: 'Note rapide…',
              isDense: true,
              filled: true,
              fillColor: context.fieldColor,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 10),
          GridView.count(
            crossAxisCount: 4,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 1.9,
            children: [for (final k in const ['7', '8', '9', '÷', '4', '5', '6', '×', '1', '2', '3', '-', '.', '0', '⌫', '+']) _key(k)],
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
              onPressed: _hasOp ? _equals : _submit,
              child: Text(
                _hasOp ? '=' : (widget.initial == null ? 'Ajouter' : 'Enregistrer'),
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _key(String k) {
    final isOp = _ops.contains(k);
    return Material(
      color: isOp ? AppColors.blue.withValues(alpha: .15) : context.fieldColor,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _press(k),
        child: Center(
          child: k == '⌫'
              ? Icon(Icons.backspace_outlined, color: context.ink)
              : Text(
                  k,
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: isOp ? context.accent : context.ink),
                ),
        ),
      ),
    );
  }
}