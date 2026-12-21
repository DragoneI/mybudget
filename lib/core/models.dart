import 'package:flutter/material.dart';

enum TxType { expense, income, transfer }

class Category {
  const Category({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
    required this.type,
    this.monthlyLimitCents,
    this.isCustom = false,
  });

  final String id;
  final String name;
  final IconData icon;
  final Color color;
  final TxType type;
  final int? monthlyLimitCents;
  final bool isCustom;
}

class Account {
  const Account({
    required this.id,
    required this.name,
    required this.icon,
    required this.initialCents,
    this.isArchived = false,
  });

  final String id;
  final String name;
  final IconData icon;
  final int initialCents;
  final bool isArchived;
}

class Tx {
  const Tx({
    required this.id,
    required this.amountCents,
    required this.type,
    required this.categoryId,
    required this.accountId,
    required this.date,
    this.toAccountId,
    this.note = '',
  });

  final String id;
  final int amountCents; // toujours > 0
  final TxType type;
  final String categoryId;
  final String accountId;
  final String? toAccountId; // requis si type == TxType.transfer
  final DateTime date;
  final String note;

  double get amount => amountCents / 100.0;
}

const defaultCategories = <Category>[
  Category(id: 'food', name: 'Alimentation', icon: Icons.restaurant_rounded, color: Color(0xFF2563EB), type: TxType.expense),
  Category(id: 'transport', name: 'Transport', icon: Icons.directions_bus_rounded, color: Color(0xFF38BDF8), type: TxType.expense),
  Category(id: 'health', name: 'Santé', icon: Icons.medication_rounded, color: Color(0xFF8B5CF6), type: TxType.expense),
  Category(id: 'groceries', name: 'Courses', icon: Icons.shopping_basket_rounded, color: Color(0xFF0EA5E9), type: TxType.expense),
  Category(id: 'rent', name: 'Loyer', icon: Icons.vpn_key_rounded, color: Color(0xFF1D4ED8), type: TxType.expense),
  Category(id: 'coffee', name: 'Café', icon: Icons.local_cafe_rounded, color: Color(0xFF14B8A6), type: TxType.expense),
  Category(id: 'fun', name: 'Loisirs', icon: Icons.confirmation_number_rounded, color: Color(0xFF6366F1), type: TxType.expense),
  Category(id: 'salary', name: 'Salaire', icon: Icons.payments_rounded, color: Color(0xFF22C55E), type: TxType.income),
  Category(id: 'freelance', name: 'Freelance', icon: Icons.work_rounded, color: Color(0xFF10B981), type: TxType.income),
  Category(id: 'transfer', name: 'Virement', icon: Icons.swap_horiz_rounded, color: Color(0xFF64748B), type: TxType.transfer),
];

const defaultAccounts = <Account>[
  Account(id: 'cash', name: 'Espèces', icon: Icons.payments_rounded, initialCents: 0),
  Account(id: 'bank', name: 'Banque', icon: Icons.account_balance_rounded, initialCents: 0),
];

int eurosToCents(double value) => (value * 100).round();

Category catByIdFrom(List<Category> list, String id) =>
    list.firstWhere((c) => c.id == id, orElse: () => defaultCategories.first);

Account accountByIdFrom(List<Account> list, String id) =>
    list.firstWhere((a) => a.id == id, orElse: () => defaultAccounts.first);