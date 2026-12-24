import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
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

    final ov = overviewCents(
      categories: categories,
      txs: txs,
      isCurrentMonth: (d) => Period.month.includes(d),
    );
    final expenseCats = categories.where((c) => c.type == TxType.expense).toList();

    return HeaderScaffold(
      title: 'Catégories',
      header: [
        SummaryHeader(
          leftLabel: 'Solde total',
          leftValue: money(ov.balanceCents / 100.0, cur),
          rightLabel: 'Dépenses du mois',
          rightValue: money(-(ov.monthExpenseCents / 100.0), cur),
          progress: ov.ratio,
          progressRight: ov.budgetCents == null ? null : money(ov.budgetCents! / 100.0, cur),
        ),
      ],
      body: GridView.count(
        crossAxisCount: 3,
        mainAxisSpacing: 18,
        crossAxisSpacing: 16,
        childAspectRatio: .85,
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
                  Text(c.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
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
                const Text('Ajouter', style: TextStyle(fontSize: 12)),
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cur = ref.watch(currencyProvider);
    final categories = ref.watch(categoriesProvider);
    final cat = catByIdFrom(categories, catId);
    final list = ref.watch(txProvider).where((t) => t.categoryId == catId).toList();

    final spentCents = list
        .where((t) => t.type == TxType.expense && Period.month.includes(t.date))
        .fold<int>(0, (s, t) => s + t.amountCents);
    final limitCents = cat.monthlyLimitCents;
    final ratio = (limitCents == null || limitCents <= 0) ? null : spentCents / limitCents;

    return HeaderScaffold(
      title: cat.name,
      leading: IconButton(
        padding: EdgeInsets.zero,
        icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
        onPressed: () => Navigator.of(context).pop(),
      ),
      header: [
        SummaryHeader(
          leftLabel: 'Ce mois',
          leftValue: money(spentCents / 100.0, cur),
          rightLabel: 'Plafond mensuel',
          rightValue: limitCents == null ? 'Aucun' : money(limitCents / 100.0, cur),
          progress: ratio,
          progressRight: limitCents == null ? null : money(limitCents / 100.0, cur),
          message: ratio == null
              ? null
              : ratio < .8
                  ? 'Tout va bien pour cette catégorie.'
                  : ratio < 1
                      ? 'Attention : plafond bientôt atteint.'
                      : 'Plafond dépassé !',
        ),
      ],
      body: list.isEmpty
          ? Center(child: Text('Aucune opération', style: TextStyle(color: context.muted)))
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              children: [for (final t in list) TxTile(tx: t, cur: cur)],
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
  static const _icons = [
    Icons.restaurant_rounded, Icons.directions_car_rounded, Icons.home_rounded, Icons.pets_rounded,
    Icons.school_rounded, Icons.sports_esports_rounded, Icons.flight_rounded, Icons.checkroom_rounded,
  ];

  final name = TextEditingController();
  final limit = TextEditingController();
  int colorIdx = 0;
  int iconIdx = 0;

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

  Future<void> _create() async {
    final trimmed = name.text.trim();
    if (trimmed.isEmpty) return;

    final rawLimit = double.tryParse(limit.text.trim().replaceAll(',', '.'));
    final limitCents = (rawLimit != null && rawLimit > 0) ? eurosToCents(rawLimit) : null;

    final newCat = Category(
      id: 'custom_${DateTime.now().microsecondsSinceEpoch}',
      name: trimmed,
      icon: _icons[iconIdx],
      color: _palette[colorIdx],
      type: TxType.expense,
      monthlyLimitCents: limitCents,
      isCustom: true,
    );

    // Enregistre dans la base, sinon la catégorie disparaît au redémarrage.
    final repo = ref.read(budgetRepoProvider);
    final notifier = ref.read(categoriesProvider.notifier);
    await repo.upsertCategory(newCat);
    if (!mounted) return;
    notifier.state = [...notifier.state, newCat];

    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    messenger.showSnackBar(SnackBar(content: Text('Catégorie « $trimmed » ajoutée')));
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
          const Text('Nouvelle catégorie', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 16),
          TextField(controller: name, decoration: _dec('Nom de la catégorie')),
          const SizedBox(height: 10),
          TextField(
            controller: limit,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: _dec('Plafond mensuel (optionnel)'),
          ),
          const SizedBox(height: 16),
          Text('Couleur', style: TextStyle(color: context.muted)),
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
          Text('Icône', style: TextStyle(color: context.muted)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (var i = 0; i < _icons.length; i++)
                GestureDetector(
                  onTap: () => setState(() => iconIdx = i),
                  child: Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: iconIdx == i ? color : color.withValues(alpha: .15),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(_icons[i], color: iconIdx == i ? Colors.white : color),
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
              child: const Text('Créer', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }
}