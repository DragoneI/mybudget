import 'package:intl/intl.dart';

String money(double v, String cur, {bool signed = false}) {
  final n = NumberFormat('#,##0.00', 'fr_FR')
      .format(v.abs())
      .replaceAll('\u202f', ' ')
      .replaceAll('\u00a0', ' ');
  final sign = v < 0 ? '-' : (signed && v > 0 ? '+' : '');
  return '$sign$n $cur';
}

/// 12.5 -> "12.5", 12.0 -> "12" (pour la calculatrice)
String plainNum(double v) {
  var s = v.toStringAsFixed(2);
  s = s.replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');
  return s;
}

const _days = ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam', 'Dim'];
const _months = ['janv.', 'févr.', 'mars', 'avr.', 'mai', 'juin', 'juil.', 'août', 'sept.', 'oct.', 'nov.', 'déc.'];

String frMonthShort(int month) => _months[month - 1];

String frDay(DateTime d) {
  final n = DateTime.now();
  final today = DateTime(n.year, n.month, n.day);
  final diff = today.difference(DateTime(d.year, d.month, d.day)).inDays;
  if (diff == 0) return "Aujourd'hui";
  if (diff == 1) return 'Hier';
  return '${_days[d.weekday - 1]} ${d.day} ${_months[d.month - 1]}';
}
