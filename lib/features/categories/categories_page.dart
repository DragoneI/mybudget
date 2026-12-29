import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/budget_widgets.dart';
import '../../core/format.dart';
import '../../core/i18n.dart';
import '../../core/icon_catalog.dart';
import '../../core/models.dart';
import '../../core/providers.dart';
import '../../core/state.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';

class CategoriesPage extends ConsumerWidget {
  const CategoriesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final txs = ref.watch(txProvider);
    final categories = ref.watch(categoriesProvider);
    final cur = ref.watch(currencyProvider);
    final appLocale = ref.watch(localeProvider);

    final ov = overviewCents(
      categories: categories,
      txs: txs,
      isCurrentMonth: (d) => Period.month.includes(d),
    );
    final expenseCats = categories
        .where((c) => c.type == TxType.expense && c.id != 'transfer')
        .toList();

    int spentOf(String id) => txs
        .where((t) => t.type == TxType.expense && t.categoryId == id && Period.month.includes(t.date))
        .fold<int>(0, (s, t) => s + t.amountCents);

    return HeaderScaffold(
      title: tr(ref, 'categories'),
      header: [
        SummaryHeader(
          leftLabel: tr(ref, 'total_balance'),
          leftValue: money(ov.balanceCents / 100.0, cur),
          rightLabel: tr(ref, 'month_expenses'),
          rightValue: money(-(ov.monthExpenseCents / 100.0), cur),
          progress: null,
          progressRight: null,
        ),
      ],
      body: GridView.count(
        crossAxisCount: 3,
        mainAxisSpacing: 18,
        crossAxisSpacing: 16,
        childAspectRatio: .72,
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
        children: [
          for (final c in expenseCats)
            GestureDetector(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => CategoryDetailPage(catId: c.id)),
              ),
              child: Column(
                children: [
                  Expanded(
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(color: c.color, borderRadius: BorderRadius.circular(22)),
                      child: Icon(c.icon, color: Colors.white, size: 34),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    c.localizedName(appLocale),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12),
                  ),
                  const SizedBox(height: 4),
                  SizedBox(
                    height: 24,
                    child: (c.monthlyLimitCents ?? 0) <= 0
                        ? null
                        : Column(
                            children: [
                              LinearProgressIndicator(
                                value: (spentOf(c.id) / c.monthlyLimitCents!).clamp(0.0, 1.0).toDouble(),
                                minHeight: 5,
                                borderRadius: BorderRadius.circular(3),
                                color: c.color,
                                backgroundColor: c.color.withValues(alpha: .18),
                              ),
                              const SizedBox(height: 3),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  if (spentOf(c.id) > c.monthlyLimitCents!)
                                    Icon(Icons.warning_amber_rounded, size: 12, color: c.color),
                                  Text(
                                    ' ${(spentOf(c.id) * 100 / c.monthlyLimitCents!).round()}%',
                                    style: const TextStyle(fontSize: 11, height: 1.1),
                                  ),
                                ],
                              ),
                            ],
                          ),
                  ),
                ],
              ),
            ),
          GestureDetector(
            onTap: () => showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              useSafeArea: true,
              backgroundColor: context.sheetColor,
              shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
              builder: (_) => const _NewCategorySheet(),
            ),
            child: Column(
              children: [
                Expanded(
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: context.strong,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: const Icon(Icons.add_rounded, color: Colors.white, size: 36),
                  ),
                ),
                const SizedBox(height: 6),
                Text(tr(ref, 'add'), style: const TextStyle(fontSize: 12)),
                const SizedBox(height: 4),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class CategoryDetailPage extends ConsumerWidget {
  const CategoryDetailPage({super.key, required this.catId});
  final String catId;

  Future<void> _editLimit(
    BuildContext context,
    WidgetRef ref,
    Category cat,
    String cur,
  ) async {
    final controller = TextEditingController(
      text: cat.monthlyLimitCents == null ? '' : plainNum(cat.monthlyLimitCents! / 100.0),
    );

    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr(ref, 'monthly_limit')),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            hintText: '0.00',
            suffixText: cur,
          ),
        ),
        actions: [
          if (cat.monthlyLimitCents != null)
            TextButton(
              onPressed: () => Navigator.of(ctx).pop('__CLEAR__'),
              child: Text(tr(ref, 'delete')),
            ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(tr(ref, 'cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text.trim()),
            child: Text(tr(ref, 'save')),
          ),
        ],
      ),
    );

    controller.dispose();
    if (result == null || !context.mounted) return;

    int? newLimitCents;
    if (result != '__CLEAR__') {
      final parsed = double.tryParse(result.replaceAll(',', '.'));
      if (parsed == null || parsed <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(trFor(ref.read(localeProvider), 'invalid_limit'))),
        );
        return;
      }
      newLimitCents = eurosToCents(double.parse(parsed.toStringAsFixed(2)));
    }

    final updated = Category(
      id: cat.id,
      name: cat.name,
      icon: cat.icon,
      color: cat.color,
      type: cat.type,
      monthlyLimitCents: newLimitCents,
      isCustom: cat.isCustom,
    );

    await ref.read(budgetRepoProvider).upsertCategory(updated);
    final notifier = ref.read(categoriesProvider.notifier);
    notifier.state = [
      for (final c in notifier.state)
        if (c.id == cat.id) updated else c,
    ];
  }

  Future<void> _deleteCategory(
    BuildContext context,
    WidgetRef ref,
    Category cat,
  ) async {
    if (!cat.isCustom) return;

    final appLocale = ref.read(localeProvider);
    final label = cat.localizedName(appLocale);
    final translatedConfirm = trFor(appLocale, 'delete_category_confirm', params: {'name': label});
    final confirmText = translatedConfirm == 'delete_category_confirm'
        ? 'Supprimer la catégorie « $label » ?'
        : translatedConfirm;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr(ref, 'delete')),
        content: Text(confirmText),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(tr(ref, 'cancel')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(tr(ref, 'delete')),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    await ref.read(budgetRepoProvider).deleteCategory(cat.id);
    if (!context.mounted) return;

    final notifier = ref.read(categoriesProvider.notifier);
    notifier.state = [
      for (final c in notifier.state)
        if (c.id != cat.id) c,
    ];

    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cur = ref.watch(currencyProvider);
    final appLocale = ref.watch(localeProvider);
    final categories = ref.watch(categoriesProvider);
    final cat = catByIdFrom(categories, catId);
    final list = ref.watch(txProvider).where((t) => t.categoryId == catId).toList();

    final spentCents = list
        .where((t) => t.type == TxType.expense && Period.month.includes(t.date))
        .fold<int>(0, (s, t) => s + t.amountCents);
    final limitCents = cat.monthlyLimitCents;
    final isExpense = cat.type == TxType.expense;

    return HeaderScaffold(
      title: cat.localizedName(appLocale),
      leading: IconButton(
        padding: EdgeInsets.zero,
        icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
        onPressed: () => Navigator.of(context).pop(),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isExpense)
            IconButton(
              tooltip: tr(ref, 'monthly_limit'),
              icon: const Icon(Icons.edit_rounded, color: Colors.white),
              onPressed: () => _editLimit(context, ref, cat, cur),
            ),
          if (cat.isCustom)
            IconButton(
              tooltip: tr(ref, 'delete'),
              icon: const Icon(Icons.delete_outline_rounded, color: Colors.white),
              onPressed: () => _deleteCategory(context, ref, cat),
            ),
        ],
      ),
      header: [
        SummaryHeader(
          leftLabel: tr(ref, 'this_month'),
          leftValue: money(spentCents / 100.0, cur),
          rightLabel: tr(ref, 'monthly_limit'),
          rightValue: limitCents == null ? tr(ref, 'none') : money(limitCents / 100.0, cur),
          progress: null,
          progressRight: null,
        ),
      ],
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          if (isExpense) ...[
            BudgetCard(
              child: Column(
                children: [
                  if (limitCents != null && limitCents > 0) ...[
                    BudgetGauge(cat: cat, spentCents: spentCents, cur: cur, lang: appLocale),
                    const SizedBox(height: 8),
                  ],
                  TextButton.icon(
                    style: TextButton.styleFrom(foregroundColor: context.ink),
                    onPressed: () => _editLimit(context, ref, cat, cur),
                    icon: Icon(Icons.tune_rounded, color: cat.color),
                    label: Text(tr(ref, limitCents == null ? 'set_limit' : 'edit_limit')),
                  ),
                  if (cat.isCustom)
                    TextButton.icon(
                      style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                      onPressed: () => _deleteCategory(context, ref, cat),
                      icon: const Icon(Icons.delete_outline_rounded),
                      label: Text(tr(ref, 'delete')),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (list.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Center(child: Text(tr(ref, 'no_transactions'), style: TextStyle(color: context.muted))),
            ),
          for (final t in list)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => openTxActionsSheet(context, ref, t, cur),
              child: TxTile(tx: t, cur: cur),
            ),
        ],
      ),
    );
  }
}

class _NewCategorySheet extends ConsumerStatefulWidget {
  const _NewCategorySheet();

  @override
  ConsumerState<_NewCategorySheet> createState() => _NewCategorySheetState();
}

class _NewCategorySheetState extends ConsumerState<_NewCategorySheet> {
  static const _palette = [
    Color(0xFF2563EB), Color(0xFF38BDF8), Color(0xFF8B5CF6), Color(0xFF14B8A6),
    Color(0xFF22C55E), Color(0xFFF59E0B), Color(0xFFEF4444), Color(0xFFEC4899),
    Color(0xFFF97316), Color(0xFF92633A),
  ];

  final List<IconData> _quickIcons = [
    Icons.restaurant_rounded,
    Icons.directions_car_rounded,
    Icons.home_rounded,
    Icons.pets_rounded,
    Icons.school_rounded,
    Icons.sports_esports_rounded,
    Icons.flight_rounded,
    Icons.checkroom_rounded,
  ];

  final name = TextEditingController();
  final limit = TextEditingController();
  int colorIdx = 0;
  late IconData selectedIcon = _quickIcons.first;

  @override
  void dispose() {
    name.dispose();
    limit.dispose();
    super.dispose();
  }

  InputDecoration _dec(String hint) => InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: context.fieldColor,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      );

  bool _sameIcon(IconData a, IconData b) =>
      a.codePoint == b.codePoint && a.fontFamily == b.fontFamily;

  Future<void> _openCatalog(Color accentColor) async {
    final picked = await showModalBottomSheet<IconData>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: context.sheetColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (_) => FractionallySizedBox(
        heightFactor: 0.92,
        child: IconCatalogSheet(
          selected: selectedIcon,
          accentColor: accentColor,
          titleBuilder: (key) => tr(ref, key),
        ),
      ),
    );

    if (picked == null || !mounted) return;
    setState(() {
      selectedIcon = picked;
      final alreadyInQuick = _quickIcons.any((ic) => _sameIcon(ic, picked));
      if (!alreadyInQuick) {
        _quickIcons.insert(0, picked);
      }
    });
  }

  Future<void> _create() async {
    final trimmed = name.text.trim();
    if (trimmed.isEmpty) return;

    final rawLimit = double.tryParse(limit.text.trim().replaceAll(',', '.'));
    final limitCents = (rawLimit != null && rawLimit > 0) ? eurosToCents(rawLimit) : null;

    final newCat = Category(
      id: 'custom_${DateTime.now().microsecondsSinceEpoch}',
      name: trimmed,
      icon: selectedIcon,
      color: _palette[colorIdx],
      type: TxType.expense,
      monthlyLimitCents: limitCents,
      isCustom: true,
    );

    final repo = ref.read(budgetRepoProvider);
    final notifier = ref.read(categoriesProvider.notifier);
    final addedMsg = tr(ref, 'category_added', params: {'name': trimmed});
    await repo.upsertCategory(newCat);
    if (!mounted) return;
    notifier.state = [...notifier.state, newCat];

    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    messenger.showSnackBar(SnackBar(content: Text(addedMsg)));
  }

  @override
  Widget build(BuildContext context) {
    final color = _palette[colorIdx];
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(24, 20, 24, 24 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(tr(ref, 'new_category'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 16),
          TextField(controller: name, decoration: _dec(tr(ref, 'category_name_hint'))),
          const SizedBox(height: 10),
          TextField(
            controller: limit,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: _dec(tr(ref, 'monthly_limit_optional')),
          ),
          const SizedBox(height: 16),
          Text(tr(ref, 'color'), style: TextStyle(color: context.muted)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (var i = 0; i < _palette.length; i++)
                GestureDetector(
                  onTap: () => setState(() => colorIdx = i),
                  child: CircleAvatar(
                    radius: 16,
                    backgroundColor: _palette[i],
                    child: colorIdx == i ? const Icon(Icons.check_rounded, color: Colors.white, size: 18) : null,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Text(tr(ref, 'icon'), style: TextStyle(color: context.muted)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final ic in _quickIcons) ...[
                Builder(
                  builder: (_) {
                    final isSelected = _sameIcon(ic, selectedIcon);
                    return GestureDetector(
                      onTap: () => setState(() => selectedIcon = ic),
                      child: Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: isSelected ? color : color.withValues(alpha: .15),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(ic, color: isSelected ? Colors.white : color),
                      ),
                    );
                  },
                ),
              ],
              GestureDetector(
                onTap: () => _openCatalog(color),
                child: Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: context.fieldColor,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: color.withValues(alpha: .35)),
                  ),
                  child: Icon(Icons.more_horiz_rounded, color: color),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: context.strong,
                foregroundColor: Colors.white,
                shape: const StadiumBorder(),
              ),
              onPressed: _create,
              child: Text(tr(ref, 'create'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }
}
