import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/material.dart';

import '../icon_catalog.dart';
import '../models.dart';
import 'app_database.dart';

class BudgetRepository {
  BudgetRepository(this._db);
  final AppDatabase _db;

  Future<void> seedDefaultsIfEmpty() async {
    final existingCats = await _db.select(_db.categoriesTable).get();
    if (existingCats.isEmpty) {
      await _db.batch((batch) {
        for (final c in defaultCategories) {
          batch.insert(
            _db.categoriesTable,
            CategoriesTableCompanion.insert(
              id: c.id,
              name: c.name,
              iconKey: c.icon.codePoint.toString(),
              colorValue: c.color.toARGB32(),
              type: c.type.name,
              monthlyLimitCents: Value(c.monthlyLimitCents),
              isCustom: Value(c.isCustom),
            ),
            mode: InsertMode.insertOrIgnore,
          );
        }
      });
    }

    await _refreshDefaultColors();
  }

  /// Applique les nouvelles couleurs aux catégories déjà enregistrées,
  /// sans toucher aux opérations.
  Future<void> _refreshDefaultColors() async {
    const changes = <String, (int, int)>{
      'food': (0xFF2563EB, 0xFFF97316),
      'transport': (0xFF38BDF8, 0xFF2563EB),
      'health': (0xFF8B5CF6, 0xFFEF4444),
      'groceries': (0xFF0EA5E9, 0xFF22C55E),
      'rent': (0xFF1D4ED8, 0xFF8B5CF6),
      'coffee': (0xFF14B8A6, 0xFF92633A),
      'fun': (0xFF6366F1, 0xFFEC4899),
    };
    for (final entry in changes.entries) {
      final (oldColor, newColor) = entry.value;
      await (_db.update(_db.categoriesTable)
            ..where((c) => c.id.equals(entry.key) & c.colorValue.equals(oldColor)))
          .write(CategoriesTableCompanion(colorValue: Value(newColor)));
    }
  }

  TxType _parseTxType(String raw) {
    for (final t in TxType.values) {
      if (t.name == raw) return t;
    }
    return TxType.expense;
  }

  Future<List<Category>> loadCategories() async {
    final rows = await _db.select(_db.categoriesTable).get();
    return rows
        .map(
          (r) => Category(
            id: r.id,
            name: r.name,
            icon: _iconFromKey(r.iconKey, Icons.category_rounded),
            color: Color(r.colorValue),
            type: _parseTxType(r.type),
            monthlyLimitCents: r.monthlyLimitCents,
            isCustom: r.isCustom,
          ),
        )
        .toList();
  }

  Future<List<Tx>> loadTransactions() async {
    final rows = await (_db.select(_db.transactionsTable)
          ..orderBy([(t) => OrderingTerm.desc(t.date)]))
        .get();
    return rows
        .map(
          (r) => Tx(
            id: r.id,
            amountCents: r.amountCents,
            type: _parseTxType(r.type),
            categoryId: r.categoryId,
            date: r.date,
            note: r.note,
          ),
        )
        .toList();
  }

  Future<void> upsertCategory(Category c) => _db.into(_db.categoriesTable).insertOnConflictUpdate(
        CategoriesTableCompanion.insert(
          id: c.id,
          name: c.name,
          iconKey: c.icon.codePoint.toString(),
          colorValue: c.color.toARGB32(),
          type: c.type.name,
          monthlyLimitCents: Value(c.monthlyLimitCents),
          isCustom: Value(c.isCustom),
        ),
      );

  /// Supprime une catégorie et réaffecte ses opérations éventuelles vers
  /// une catégorie existante (par défaut la première autre catégorie disponible).
  Future<void> deleteCategory(String id, {String? fallbackCategoryId}) async {
    await _db.transaction(() async {
      final remaining = await (_db.select(_db.categoriesTable)
            ..where((c) => c.id.isNotValue(id)))
          .get();

      String? targetId = fallbackCategoryId;
      if (targetId == null || targetId == id || !remaining.any((c) => c.id == targetId)) {
        final preferred = remaining.firstWhere(
          (c) => c.id == 'food' || c.id == 'other' || c.id == 'transfer',
          orElse: () => remaining.first,
        );
        targetId = remaining.isEmpty ? null : preferred.id;
      }

      if (targetId != null) {
        await (_db.update(_db.transactionsTable)..where((t) => t.categoryId.equals(id)))
            .write(TransactionsTableCompanion(categoryId: Value(targetId)));
      }

      await (_db.delete(_db.categoriesTable)..where((c) => c.id.equals(id))).go();
    });
  }

  Future<void> upsertTx(Tx t) => _db.into(_db.transactionsTable).insertOnConflictUpdate(
        TransactionsTableCompanion.insert(
          id: t.id,
          amountCents: t.amountCents,
          type: t.type.name,
          categoryId: t.categoryId,
          accountId: 'default',
          date: t.date,
          note: Value(t.note),
        ),
      );

  Future<void> deleteTx(String id) =>
      (_db.delete(_db.transactionsTable)..where((t) => t.id.equals(id))).go();

  Future<String> exportJson() async {
    final cats = await loadCategories();
    final txs = await loadTransactions();
    return const JsonEncoder.withIndent('  ').convert({
      'version': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'categories': [
        for (final c in cats)
          {
            'id': c.id,
            'name': c.name,
            'iconCodePoint': c.icon.codePoint,
            'colorValue': c.color.toARGB32(),
            'type': c.type.name,
            'monthlyLimitCents': c.monthlyLimitCents,
            'isCustom': c.isCustom,
          }
      ],
      'transactions': [
        for (final t in txs)
          {
            'id': t.id,
            'amountCents': t.amountCents,
            'type': t.type.name,
            'categoryId': t.categoryId,
            'date': t.date.toIso8601String(),
            'note': t.note,
          }
      ],
    });
  }

  Future<void> importJson(String raw) async {
    final data = jsonDecode(raw) as Map<String, dynamic>;
    final cats = (data['categories'] as List<dynamic>? ?? const []);
    final txs = (data['transactions'] as List<dynamic>? ?? const []);

    await _db.transaction(() async {
      await _db.delete(_db.transactionsTable).go();
      await _db.delete(_db.categoriesTable).go();

      for (final item in cats) {
        final m = item as Map<String, dynamic>;
        await _db.into(_db.categoriesTable).insert(
              CategoriesTableCompanion.insert(
                id: m['id'] as String,
                name: m['name'] as String,
                iconKey: (m['iconCodePoint'] ?? Icons.category_rounded.codePoint).toString(),
                colorValue: (m['colorValue'] as num?)?.toInt() ?? 0xFF2563EB,
                type: m['type'] as String? ?? 'expense',
                monthlyLimitCents: Value((m['monthlyLimitCents'] as num?)?.toInt()),
                isCustom: Value(m['isCustom'] as bool? ?? false),
              ),
            );
      }
      for (final item in txs) {
        final m = item as Map<String, dynamic>;
        await _db.into(_db.transactionsTable).insert(
              TransactionsTableCompanion.insert(
                id: m['id'] as String,
                amountCents: (m['amountCents'] as num).toInt(),
                type: m['type'] as String? ?? 'expense',
                categoryId: m['categoryId'] as String,
                accountId: (m['accountId'] as String?) ?? 'default',
                date: DateTime.parse(m['date'] as String),
                note: Value(m['note'] as String? ?? ''),
              ),
            );
      }
    });
  }

  static final Map<int, IconData> _knownIcons = {
    for (final icon in const [
      Icons.restaurant_rounded,
      Icons.directions_bus_rounded,
      Icons.medication_rounded,
      Icons.shopping_basket_rounded,
      Icons.vpn_key_rounded,
      Icons.local_cafe_rounded,
      Icons.confirmation_number_rounded,
      Icons.payments_rounded,
      Icons.work_rounded,
      Icons.directions_car_rounded,
      Icons.home_rounded,
      Icons.pets_rounded,
      Icons.school_rounded,
      Icons.sports_esports_rounded,
      Icons.flight_rounded,
      Icons.checkroom_rounded,
      Icons.category_rounded,
    ])
      icon.codePoint: icon,
    for (final section in kIconCatalog)
      for (final icon in section.icons) icon.codePoint: icon,
  };

  IconData _iconFromKey(String key, IconData fallback) {
    final code = int.tryParse(key);
    if (code == null) return fallback;
    return _knownIcons[code] ?? fallback;
  }
}