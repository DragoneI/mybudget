import 'package:flutter/material.dart';

class AppColors {
  static const navy = Color(0xFF0F172A);
  static const navySoft = Color(0xFF1E293B);
  static const mint = Color(0xFFEDFAF3);
  static const sky = Color(0xFF6BA9FF);
  static const blue = Color(0xFF2563EB);
  static const income = Color(0xFF22C55E);
  static const warn = Color(0xFFF59E0B);
  static const danger = Color(0xFFEF4444);
}

ThemeData buildTheme(Brightness brightness) {
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    fontFamily: 'Poppins', // retombe sur la police système si Poppins n'est pas déclarée
    colorScheme: ColorScheme.fromSeed(seedColor: AppColors.blue, brightness: brightness),
    scaffoldBackgroundColor: AppColors.navy,
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}

extension ThemeX on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
  Color get sheetColor => isDark ? AppColors.navySoft : AppColors.mint;
  Color get fieldColor => isDark ? AppColors.navy : Colors.white;
  Color get ink => isDark ? Colors.white : AppColors.navy;
  Color get muted => isDark ? Colors.white60 : Colors.black54;
  Color get accent => isDark ? AppColors.sky : AppColors.blue;
  Color get strong => isDark ? AppColors.blue : AppColors.navy;
}
