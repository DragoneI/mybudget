import 'package:flutter/material.dart';

import 'i18n.dart';

enum TxType { expense, income }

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

  String localizedName(AppLocale locale) {
    if (isCustom) return name;
    const map = <String, Map<AppLocale, String>>{
      'food': {
        AppLocale.en: 'Food',
        AppLocale.fr: 'Alimentation',
        AppLocale.ar: 'الطعام',
        AppLocale.es: 'Comida',
      },
      'transport': {
        AppLocale.en: 'Transport',
        AppLocale.fr: 'Transport',
        AppLocale.ar: 'النقل',
        AppLocale.es: 'Transporte',
      },
      'health': {
        AppLocale.en: 'Health',
        AppLocale.fr: 'Santé',
        AppLocale.ar: 'الصحة',
        AppLocale.es: 'Salud',
      },
      'groceries': {
        AppLocale.en: 'Groceries',
        AppLocale.fr: 'Courses',
        AppLocale.ar: 'البقالة',
        AppLocale.es: 'Compras',
      },
      'rent': {
        AppLocale.en: 'Rent',
        AppLocale.fr: 'Loyer',
        AppLocale.ar: 'الإيجار',
        AppLocale.es: 'Alquiler',
      },
      'coffee': {
        AppLocale.en: 'Coffee',
        AppLocale.fr: 'Café',
        AppLocale.ar: 'قهوة',
        AppLocale.es: 'Café',
      },
      'fun': {
        AppLocale.en: 'Fun',
        AppLocale.fr: 'Loisirs',
        AppLocale.ar: 'ترفيه',
        AppLocale.es: 'Ocio',
      },
      'salary': {
        AppLocale.en: 'Salary',
        AppLocale.fr: 'Salaire',
        AppLocale.ar: 'الراتب',
        AppLocale.es: 'Salario',
      },
      'freelance': {
        AppLocale.en: 'Freelance',
        AppLocale.fr: 'Freelance',
        AppLocale.ar: 'عمل حر',
        AppLocale.es: 'Autónomo',
      },
    };
    return map[id]?[locale] ?? name;
  }
}

class Tx {
  const Tx({
    required this.id,
    required this.amountCents,
    required this.type,
    required this.categoryId,
    required this.date,
    this.note = '',
  });

  final String id;
  final int amountCents; // toujours > 0
  final TxType type;
  final String categoryId;
  final DateTime date;
  final String note;

  double get amount => amountCents / 100.0;
}

const defaultCategories = <Category>[
  Category(id: 'food', name: 'Alimentation', icon: Icons.restaurant_rounded, color: Color(0xFFF97316), type: TxType.expense),
  Category(id: 'transport', name: 'Transport', icon: Icons.directions_bus_rounded, color: Color(0xFF2563EB), type: TxType.expense),
  Category(id: 'health', name: 'Santé', icon: Icons.medication_rounded, color: Color(0xFFEF4444), type: TxType.expense),
  Category(id: 'groceries', name: 'Courses', icon: Icons.shopping_basket_rounded, color: Color(0xFF22C55E), type: TxType.expense),
  Category(id: 'rent', name: 'Loyer', icon: Icons.vpn_key_rounded, color: Color(0xFF8B5CF6), type: TxType.expense),
  Category(id: 'coffee', name: 'Café', icon: Icons.local_cafe_rounded, color: Color(0xFF92633A), type: TxType.expense),
  Category(id: 'fun', name: 'Loisirs', icon: Icons.confirmation_number_rounded, color: Color(0xFFEC4899), type: TxType.expense),
  Category(id: 'salary', name: 'Salaire', icon: Icons.payments_rounded, color: Color(0xFF22C55E), type: TxType.income),
  Category(id: 'freelance', name: 'Freelance', icon: Icons.work_rounded, color: Color(0xFF10B981), type: TxType.income),
];

int eurosToCents(double value) => (value * 100).round();

Category catByIdFrom(List<Category> list, String id) =>
    list.firstWhere((c) => c.id == id, orElse: () => defaultCategories.first);