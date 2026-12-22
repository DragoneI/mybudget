import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/material.dart';

import '../models.dart';
import 'app_database.dart';

class BudgetRepository {
  BudgetRepository(this._db);
  final AppDatabase _db;

  Future<void> seedDefaultsIfEmpty() async {
    final existingAccounts = await _db.select(_db.accountsTable).get();
    if (existingAccounts.isEmpty) {
      await _db.batch((batch) {
        for (final a in defaultAccounts) {
          batch.insert(
            _db.accountsTable,
            AccountsTableCompanion.insert(
              id: a.id,
              name: a.name,
              iconKey: a.icon.codePoint.toString(),
              initialCents: Value(a.initialCents),
              isArchived: Value(a.isArchived),
            ),
            mode: InsertMode.insertOrIgnore,
          );
        }
      });
    }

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
  }

  Future<List<Account>> loadAccounts() async {
    final rows = await _db.select(_db.accountsTable).get();
    return rows
        .map(
          (r) => Account(
            id: r.id,
            name: r.name,
            icon: _iconFromKey(r.iconKey, Icons.account_balance_wallet_rounded),
            initialCents: r.initialCents,
            isArchived: r.isArchived,
          ),
        )
        .toList();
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
            type: TxType.values.byName(r.type),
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
            type: TxType.values.byName(r.type),
            categoryId: r.categoryId,
            accountId: r.accountId,
            toAccountId: r.toAccountId,
            date: r.date,
            note: r.note,
          ),
        )
        .toList();
  }

  Future<void> upsertAccount(Account a) => _db.into(_db.accountsTable).insertOnConflictUpdate(
        AccountsTableCompanion.insert(
          id: a.id,
          name: a.name,
          iconKey: a.icon.codePoint.toString(),
          initialCents: Value(a.initialCents),
          isArchived: Value(a.isArchived),
        ),
      );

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

  Future<void> upsertTx(Tx t) => _db.into(_db.transactionsTable).insertOnConflictUpdate(
        TransactionsTableCompanion.insert(
          id: t.id,
          amountCents: t.amountCents,
          type: t.type.name,
          categoryId: t.categoryId,
          accountId: t.accountId,
          toAccountId: Value(t.toAccountId),
          date: t.date,
          note: Value(t.note),
        ),
      );

  Future<void> deleteTx(String id) =>
      (_db.delete(_db.transactionsTable)..where((t) => t.id.equals(id))).go();

  Future<String> exportJson() async {
    final accs = await loadAccounts();
    final cats = await loadCategories();
    final txs = await loadTransactions();
    return const JsonEncoder.withIndent('  ').convert({
      'version': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'accounts': [
        for (final a in accs)
          {
            'id': a.id,
            'name': a.name,
            'iconCodePoint': a.icon.codePoint,
            'initialCents': a.initialCents,
            'isArchived': a.isArchived,
          }
      ],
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
            'accountId': t.accountId,
            'toAccountId': t.toAccountId,
            'date': t.date.toIso8601String(),
            'note': t.note,
          }
      ],
    });
  }

  Future<void> importJson(String raw) async {
    final data = jsonDecode(raw) as Map<String, dynamic>;
    final accs = (data['accounts'] as List<dynamic>? ?? const []);
    final cats = (data['categories'] as List<dynamic>? ?? const []);
    final txs = (data['transactions'] as List<dynamic>? ?? const []);

    await _db.transaction(() async {
      await _db.delete(_db.transactionsTable).go();
      await _db.delete(_db.categoriesTable).go();
      await _db.delete(_db.accountsTable).go();

      for (final item in accs) {
        final m = item as Map<String, dynamic>;
        await _db.into(_db.accountsTable).insert(
              AccountsTableCompanion.insert(
                id: m['id'] as String,
                name: m['name'] as String,
                iconKey: (m['iconCodePoint'] ?? Icons.account_balance_wallet_rounded.codePoint).toString(),
                initialCents: Value((m['initialCents'] as num?)?.toInt() ?? 0),
                isArchived: Value(m['isArchived'] as bool? ?? false),
              ),
            );
      }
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
                accountId: m['accountId'] as String,
                toAccountId: Value(m['toAccountId'] as String?),
                date: DateTime.parse(m['date'] as String),
                note: Value(m['note'] as String? ?? ''),
              ),
            );
      }
    });
  }

static const Map<int, IconData> _knownIcons = {
    0xe56c: Icons.restaurant_rounded,
    0xe1d5: Icons.directions_car_rounded,
    0xe318: Icons.home_rounded,
    0xe4a1: Icons.pets_rounded,
    0xe559: Icons.school_rounded,
    0xe5f8: Icons.sports_esports_rounded,
    0xe270: Icons.flight_rounded,
    0xe152: Icons.checkroom_rounded,
    0xe04f: Icons.account_balance_wallet_rounded,
    0xe148: Icons.category_rounded,
  };

  IconData _iconFromKey(String key, IconData fallback) {
    final code = int.tryParse(key);
    if (code == null) return fallback;
    return _knownIcons[code] ?? fallback;
  }
}