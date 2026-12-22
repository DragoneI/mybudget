import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppPrefs {
  AppPrefs(this._prefs);
  final SharedPreferences _prefs;

  static const _kOnboarding = 'onboarding_done';
  static const _kCurrency = 'currency';
  static const _kTheme = 'theme_mode';
  static const _kLock = 'biometric_lock';
  static const _kReminder = 'reminder_enabled';
  static const _kReminderHour = 'reminder_hour';
  static const _kReminderMinute = 'reminder_minute';
  static const _kUserName = 'user_name';
  static const _kAvatarPath = 'avatar_path';

  bool get onboardingDone => _prefs.getBool(_kOnboarding) ?? false;
  Future<void> setOnboardingDone(bool v) => _prefs.setBool(_kOnboarding, v);

  String get currency => _prefs.getString(_kCurrency) ?? 'MAD';
  Future<void> setCurrency(String v) => _prefs.setString(_kCurrency, v);

  ThemeMode get themeMode => switch (_prefs.getString(_kTheme)) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };

  Future<void> setThemeMode(ThemeMode mode) =>
      _prefs.setString(_kTheme, mode.name);

  bool get biometricLock => _prefs.getBool(_kLock) ?? false;
  Future<void> setBiometricLock(bool v) => _prefs.setBool(_kLock, v);

  bool get reminderEnabled => _prefs.getBool(_kReminder) ?? true;
  Future<void> setReminderEnabled(bool v) => _prefs.setBool(_kReminder, v);

  TimeOfDay get reminderTime => TimeOfDay(
        hour: _prefs.getInt(_kReminderHour) ?? 20,
        minute: _prefs.getInt(_kReminderMinute) ?? 0,
      );

  Future<void> setReminderTime(TimeOfDay t) async {
    await _prefs.setInt(_kReminderHour, t.hour);
    await _prefs.setInt(_kReminderMinute, t.minute);
  }

  String get userName => _prefs.getString(_kUserName) ?? '';
  Future<void> setUserName(String v) => _prefs.setString(_kUserName, v.trim());

  String? get avatarPath {
    final p = _prefs.getString(_kAvatarPath);
    if (p == null || p.isEmpty) return null;
    return p;
  }

  Future<void> setAvatarPath(String? path) async {
    if (path == null || path.isEmpty) {
      await _prefs.remove(_kAvatarPath);
    } else {
      await _prefs.setString(_kAvatarPath, path);
    }
  }
}