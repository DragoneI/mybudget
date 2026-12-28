import 'package:flutter/material.dart';

import 'format.dart';
import 'i18n.dart';
import 'models.dart';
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