import 'package:intl/intl.dart';

import 'i18n.dart';

const Set<String> _kZeroDecimalCurrencies = {'JPY', 'KRW'};

String money(double v, String cur, {bool signed = false}) {
  final upper = cur.trim().toUpperCase();
  final pattern = _kZeroDecimalCurrencies.contains(upper) ? '#,##0' : '#,##0.00';
  final n = NumberFormat(pattern, 'fr_FR')
      .format(v.abs())
      .replaceAll('\u202f', ' ')
      .replaceAll('\u00a0', ' ');
  final sign = v < 0 ? '-' : (signed && v > 0 ? '+' : '');
  return '$sign$n $upper';
}

/// 12.5 -> "12.5", 12.0 -> "12" (pour la calculatrice)
String plainNum(double v) {
  var s = v.toStringAsFixed(2);
  s = s.replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');
  return s;
}

const _daysFr = ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam', 'Dim'];
const _monthsFr = [
  'janv.',
  'févr.',
  'mars',
  'avr.',
  'mai',
  'juin',
  'juil.',
  'août',
  'sept.',
  'oct.',
  'nov.',
  'déc.',
];

const _daysEn = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _monthsEn = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

const _daysEs = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];
const _monthsEs = [
  'ene.',
  'feb.',
  'mar.',
  'abr.',
  'may.',
  'jun.',
  'jul.',
  'ago.',
  'sept.',
  'oct.',
  'nov.',
  'dic.',
];

const _daysAr = [
  'الإثنين',
  'الثلاثاء',
  'الأربعاء',
  'الخميس',
  'الجمعة',
  'السبت',
  'الأحد',
];
const _monthsAr = [
  'يناير',
  'فبراير',
  'مارس',
  'أبريل',
  'مايو',
  'يونيو',
  'يوليو',
  'أغسطس',
  'سبتمبر',
  'أكتوبر',
  'نوفمبر',
  'ديسمبر',
];

String frMonthShort(int month) => _monthsFr[month - 1];

String frDay(DateTime d) {
  final n = DateTime.now();
  final today = DateTime(n.year, n.month, n.day);
  final diff = today.difference(DateTime(d.year, d.month, d.day)).inDays;
  if (diff == 0) return "Aujourd'hui";
  if (diff == 1) return 'Hier';
  return '${_daysFr[d.weekday - 1]} ${d.day} ${_monthsFr[d.month - 1]}';
}

String localizedMonthShort(int month, AppLocale locale) {
  final idx = (month - 1).clamp(0, 11);
  switch (locale) {
    case AppLocale.en:
      return _monthsEn[idx];
    case AppLocale.fr:
      return _monthsFr[idx];
    case AppLocale.ar:
      return _monthsAr[idx];
    case AppLocale.es:
      return _monthsEs[idx];
  }
}

String localizedDay(DateTime d, AppLocale locale) {
  final n = DateTime.now();
  final today = DateTime(n.year, n.month, n.day);
  final diff = today.difference(DateTime(d.year, d.month, d.day)).inDays;

  if (diff == 0) {
    switch (locale) {
      case AppLocale.en:
        return 'Today';
      case AppLocale.fr:
        return "Aujourd'hui";
      case AppLocale.ar:
        return 'اليوم';
      case AppLocale.es:
        return 'Hoy';
    }
  }
  if (diff == 1) {
    switch (locale) {
      case AppLocale.en:
        return 'Yesterday';
      case AppLocale.fr:
        return 'Hier';
      case AppLocale.ar:
        return 'أمس';
      case AppLocale.es:
        return 'Ayer';
    }
  }

  final weekdayIdx = (d.weekday - 1).clamp(0, 6);
  final monthIdx = (d.month - 1).clamp(0, 11);
  switch (locale) {
    case AppLocale.en:
      return '${_daysEn[weekdayIdx]} ${d.day} ${_monthsEn[monthIdx]}';
    case AppLocale.fr:
      return '${_daysFr[weekdayIdx]} ${d.day} ${_monthsFr[monthIdx]}';
    case AppLocale.ar:
      return '${_daysAr[weekdayIdx]} ${d.day} ${_monthsAr[monthIdx]}';
    case AppLocale.es:
      return '${_daysEs[weekdayIdx]} ${d.day} ${_monthsEs[monthIdx]}';
  }
}