import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../database/budget_repository.dart';
import '../models.dart';
import '../providers.dart';
import '../state.dart';

class JsonBackupService {
  JsonBackupService(this._ref);
  final WidgetRef _ref;

  static const Map<int, IconData> _knownIcons = {
    0xe040: Icons.account_balance_wallet_rounded,
    0xe041: Icons.account_balance_rounded,
    0xe570: Icons.shopping_bag_rounded,
    0xe56c: Icons.restaurant_rounded,
    0xe532: Icons.directions_car_rounded,
    0xe88a: Icons.home_rounded,
    0xe8f9: Icons.payments_rounded,
    0xe5d3: Icons.category_rounded,
  };

  IconData _iconFromCodePoint(int? codePoint, {required IconData fallback}) {
    if (codePoint == null) return fallback;
    return _knownIcons[codePoint] ?? fallback;
  }

  Future<File> exportToFile() async {
    final prefs = _ref.read(prefsProvider);
    final accounts = _ref.read(accountsProvider);
    final categories = _ref.read(categoriesProvider);
    final txs = _ref.read(txProvider);

    final payload = {
      'app': 'myBudget',
      'version': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'currency': prefs.currency,
      'themeMode': prefs.themeMode.name,
      'userName': prefs.userName,
      'accounts': [
        for (final a in accounts)
          {
            'id': a.id,
            'name': a.name,
            'iconCodePoint': a.icon.codePoint,
            'initialCents': a.initialCents,
            'isArchived': a.isArchived,
          },
      ],
      'categories': [
        for (final c in categories)
          {
            'id': c.id,
            'name': c.name,
            'type': c.type.name,
            'iconCodePoint': c.icon.codePoint,
            'colorValue': c.color.toARGB32(),
            'monthlyLimitCents': c.monthlyLimitCents,
          },
      ],
      'transactions': [
        for (final t in txs)
          {
            'id': t.id,
            'type': t.type.name,
            'amountCents': t.amountCents,
            'categoryId': t.categoryId,
            'accountId': t.accountId,
            'toAccountId': t.toAccountId,
            'date': t.date.toIso8601String(),
            'note': t.note,
          },
      ],
    };

    final dir = await getTemporaryDirectory();
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final file = File('${dir.path}/mybudget_backup_$stamp.json');
    await file.writeAsString(
      const JsonEncoder.withIndent('  ').convert(payload),
      flush: true,
    );
    return file;
  }

  Future<void> shareExport() async {
    final file = await exportToFile();
    await Share.shareXFiles(
      [XFile(file.path)],
      text: 'Sauvegarde myBudget',
    );
  }

  Future<int> importFromPicker(BudgetRepository repo) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    if (result == null || result.files.single.path == null) return 0;

    final raw = await File(result.files.single.path!).readAsString();
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Format de sauvegarde invalide.');
    }

    final prefs = _ref.read(prefsProvider);
    final currency = decoded['currency'];
    if (currency is String && const {'MAD', 'EUR', 'USD'}.contains(currency)) {
      await prefs.setCurrency(currency);
      _ref.read(currencyProvider.notifier).state = currency;
    }

    final userName = decoded['userName'];
    if (userName is String) {
      await prefs.setUserName(userName);
      _ref.read(userNameProvider.notifier).state = userName.trim();
    }

    final rawAccounts = (decoded['accounts'] as List<dynamic>? ?? const []);
    final accounts = <Account>[];
    for (final item in rawAccounts) {
      if (item is! Map<String, dynamic>) continue;
      final acc = Account(
        id: item['id'] as String,
        name: item['name'] as String,
        icon: _iconFromCodePoint(
          item['iconCodePoint'] as int?,
          fallback: Icons.account_balance_wallet_rounded,
        ),
        initialCents: (item['initialCents'] as int?) ?? 0,
        isArchived: (item['isArchived'] as bool?) ?? false,
      );
      accounts.add(acc);
      await repo.upsertAccount(acc);
    }
    if (accounts.isNotEmpty) {
      _ref.read(accountsProvider.notifier).state = accounts;
    }

    final rawCats = (decoded['categories'] as List<dynamic>? ?? const []);
    final categories = <Category>[];
    for (final item in rawCats) {
      if (item is! Map<String, dynamic>) continue;
      final typeStr = item['type'] as String? ?? 'expense';
      final cat = Category(
        id: item['id'] as String,
        name: item['name'] as String,
        type: TxType.values.firstWhere(
          (e) => e.name == typeStr,
          orElse: () => TxType.expense,
        ),
        icon: _iconFromCodePoint(
          item['iconCodePoint'] as int?,
          fallback: Icons.category_rounded,
        ),
        color: Color((item['colorValue'] as int?) ?? 0xFF2563EB),
        monthlyLimitCents: item['monthlyLimitCents'] as int?,
      );
      categories.add(cat);
      await repo.upsertCategory(cat);
    }
    if (categories.isNotEmpty) {
      _ref.read(categoriesProvider.notifier).state = categories;
    }

    final rawTxs = (decoded['transactions'] as List<dynamic>? ?? const []);
    final txs = <Tx>[];
    for (final item in rawTxs) {
      if (item is! Map<String, dynamic>) continue;
      final typeStr = item['type'] as String? ?? 'expense';
      final tx = Tx(
        id: item['id'] as String,
        type: TxType.values.firstWhere(
          (e) => e.name == typeStr,
          orElse: () => TxType.expense,
        ),
        amountCents: (item['amountCents'] as int?) ?? 0,
        categoryId: item['categoryId'] as String,
        accountId: item['accountId'] as String,
        toAccountId: item['toAccountId'] as String?,
        date: DateTime.parse(item['date'] as String),
        note: (item['note'] as String?) ?? '',
      );
      txs.add(tx);
      await repo.upsertTx(tx);
    }
    _ref.read(txProvider.notifier).setAll(txs);

    return txs.length;
  }
}