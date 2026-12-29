import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/backup/json_backup_service.dart';
import '../../core/i18n.dart';
import '../../core/notifications/reminder_service.dart';
import '../../core/providers.dart';
import '../../core/state.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../core/widgets/profile_avatar_button.dart';

class _CurrencyItem {
  const _CurrencyItem(this.code, this.symbol, this.label);

  final String code;
  final String symbol;
  final String label;
}

const List<_CurrencyItem> _kCurrencies = [
  _CurrencyItem('USD', r'$', 'US Dollar'),
  _CurrencyItem('EUR', '€', 'Euro'),
  _CurrencyItem('GBP', '£', 'British Pound'),
  _CurrencyItem('MAD', 'MAD', 'Moroccan Dirham'),
  _CurrencyItem('CAD', r'CA$', 'Canadian Dollar'),
  _CurrencyItem('AUD', r'A$', 'Australian Dollar'),
  _CurrencyItem('CHF', 'CHF', 'Swiss Franc'),
  _CurrencyItem('JPY', '¥', 'Japanese Yen'),
  _CurrencyItem('CNY', '¥', 'Chinese Yuan'),
  _CurrencyItem('RUB', '₽', 'Russian Ruble'),
  _CurrencyItem('AED', 'AED', 'UAE Dirham'),
  _CurrencyItem('SAR', 'SAR', 'Saudi Riyal'),
  _CurrencyItem('DZD', 'DZD', 'Algerian Dinar'),
  _CurrencyItem('TND', 'TND', 'Tunisian Dinar'),
  _CurrencyItem('EGP', 'EGP', 'Egyptian Pound'),
  _CurrencyItem('INR', '₹', 'Indian Rupee'),
  _CurrencyItem('BRL', r'R$', 'Brazilian Real'),
  _CurrencyItem('MXN', r'MX$', 'Mexican Peso'),
  _CurrencyItem('TRY', '₺', 'Turkish Lira'),
  _CurrencyItem('KRW', '₩', 'South Korean Won'),
];

const Set<String> _kPinnedBaseCurrencies = {'USD', 'EUR', 'GBP'};
const String _kFourthCurrencySlotKey = 'custom_fourth_currency_slot';

class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  bool eveningReminder = true;
  TimeOfDay eveningTime = const TimeOfDay(hour: 20, minute: 0);
  bool middayReminder = false;
  TimeOfDay middayTime = const TimeOfDay(hour: 13, minute: 30);
  String fourthCurrencySlot = 'MAD';
  bool _loadedPrefs = false;
  bool _busyBackup = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loadedPrefs) return;
    _loadedPrefs = true;

    final prefs = ref.read(prefsProvider);
    eveningReminder = prefs.reminderEnabled;
    eveningTime = prefs.reminderTime;
    middayReminder = prefs.middayReminderEnabled;
    middayTime = prefs.middayReminderTime;
    _loadFourthCurrencySlot();
  }

  Future<void> _loadFourthCurrencySlot() async {
    final sp = await SharedPreferences.getInstance();
    final saved = sp.getString(_kFourthCurrencySlotKey)?.trim().toUpperCase();
    final currentCur = ref.read(currencyProvider).trim().toUpperCase();

    var resolved = 'MAD';
    if (saved != null && _isKnownCurrency(saved) && !_kPinnedBaseCurrencies.contains(saved)) {
      resolved = saved;
    } else if (_isKnownCurrency(currentCur) && !_kPinnedBaseCurrencies.contains(currentCur)) {
      resolved = currentCur;
    }

    if (!mounted) return;
    setState(() => fourthCurrencySlot = resolved);
  }

  bool _isKnownCurrency(String code) =>
      _kCurrencies.any((item) => item.code == code);

  _CurrencyItem _currencyMeta(String code) {
    final upper = code.trim().toUpperCase();
    return _kCurrencies.firstWhere(
      (item) => item.code == upper,
      orElse: () => _CurrencyItem(upper, upper, upper),
    );
  }

  Future<void> _applyCurrency(String code) async {
    final upper = code.trim().toUpperCase();
    final prefs = ref.read(prefsProvider);

    ref.read(currencyProvider.notifier).state = upper;
    await prefs.setCurrency(upper);

    if (!_kPinnedBaseCurrencies.contains(upper)) {
      final sp = await SharedPreferences.getInstance();
      await sp.setString(_kFourthCurrencySlotKey, upper);
      if (mounted) {
        setState(() => fourthCurrencySlot = upper);
      }
    }
  }

  Future<void> _openCurrencyPicker(String currentCode) async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: context.sheetColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => SafeArea(
        child: FractionallySizedBox(
          heightFactor: 0.78,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        tr(ref, 'currency'),
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: ListView.separated(
                  itemCount: _kCurrencies.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final item = _kCurrencies[i];
                    final isSelected = item.code == currentCode.toUpperCase();
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: context.fieldColor,
                        child: Text(
                          item.symbol,
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                      ),
                      title: Text('${item.code} — ${item.label}'),
                      trailing: isSelected ? const Icon(Icons.check_rounded) : null,
                      onTap: () => Navigator.of(ctx).pop(item.code),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (picked != null && mounted) {
      await _applyCurrency(picked);
    }
  }

  Future<void> _syncNotifications({bool askExactAlarm = true}) async {
    final userName = ref.read(userNameProvider);
    await ReminderService.instance.syncReminders(
      eveningEnabled: eveningReminder,
      eveningTime: eveningTime,
      middayEnabled: middayReminder,
      middayTime: middayTime,
      userName: userName,
      askExactAlarm: askExactAlarm,
      lang: ref.read(localeProvider),
    );
  }

  Future<void> _exportJson() async {
    if (_busyBackup) return;
    setState(() => _busyBackup = true);
    try {
      await JsonBackupService(ref).shareExport();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('JSON export failed.')),
      );
    } finally {
      if (mounted) setState(() => _busyBackup = false);
    }
  }

  Future<void> _importJson() async {
    if (_busyBackup) return;
    setState(() => _busyBackup = true);
    try {
      final repo = ref.read(budgetRepoProvider);
      final count = await JsonBackupService(ref).importFromPicker(repo);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Backup restored ($count).')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invalid or unreadable JSON file.')),
      );
    } finally {
      if (mounted) setState(() => _busyBackup = false);
    }
  }

  Widget _section(String title) => Padding(
        padding: const EdgeInsets.only(top: 22, bottom: 8),
        child: Text(
          title,
          style: TextStyle(color: context.muted, fontWeight: FontWeight.w600),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final cur = ref.watch(currencyProvider).trim().toUpperCase();
    final mode = ref.watch(themeModeProvider);
    final currentLocale = ref.watch(localeProvider);
    final prefs = ref.read(prefsProvider);

    final visibleCurrencies = <String>[
      'USD',
      'EUR',
      'GBP',
      fourthCurrencySlot,
    ];

    return HeaderScaffold(
      title: tr(ref, 'settings'),
      trailing: const ProfileAvatarButton(radius: 20),
      // Material : évite l'erreur « ListTile ink splashes may be invisible ».
      body: Material(
        type: MaterialType.transparency,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          children: [
            _section(tr(ref, 'language')),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final l in AppLocale.values)
                  ChoiceChip(
                    label: Text(l.label),
                    selected: currentLocale == l,
                    showCheckmark: false,
                    onSelected: (_) async {
                      ref.read(localeProvider.notifier).state = l;
                      final sp = await SharedPreferences.getInstance();
                      await sp.setString('app_locale', l.code);
                      if (!mounted) return;
                      // Reprogramme les rappels dans la nouvelle langue.
                      await _syncNotifications(askExactAlarm: false);
                    },
                  ),
              ],
            ),
            _section(tr(ref, 'appearance')),
            AppSegmented<ThemeMode>(
              items: {
                ThemeMode.system: tr(ref, 'auto'),
                ThemeMode.light: tr(ref, 'light'),
                ThemeMode.dark: tr(ref, 'dark'),
              },
              value: mode,
              onChanged: (m) async {
                ref.read(themeModeProvider.notifier).state = m;
                await prefs.setThemeMode(m);
              },
            ),
            _section(tr(ref, 'currency')),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in visibleCurrencies)
                  ChoiceChip(
                    label: Text(_currencyMeta(c).code),
                    selected: cur == c,
                    showCheckmark: false,
                    onSelected: (_) => _applyCurrency(c),
                  ),
                ActionChip(
                  avatar: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('+'),
                  onPressed: () => _openCurrencyPicker(cur),
                ),
              ],
            ),
            _section(tr(ref, 'reminders')),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(tr(ref, 'evening_reminder')),
              value: eveningReminder,
              onChanged: (v) async {
                setState(() => eveningReminder = v);
                await prefs.setReminderEnabled(v);
                await _syncNotifications();
              },
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              enabled: eveningReminder,
              leading: const Icon(Icons.schedule_rounded),
              title: Text(tr(ref, 'evening_time')),
              trailing: Text(
                eveningTime.format(context),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              onTap: () async {
                final t = await showTimePicker(
                  context: context,
                  initialTime: eveningTime,
                );
                if (t != null && mounted) {
                  setState(() => eveningTime = t);
                  await prefs.setReminderTime(t);
                  await _syncNotifications();
                }
              },
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(tr(ref, 'midday_reminder')),
              value: middayReminder,
              onChanged: (v) async {
                setState(() => middayReminder = v);
                await prefs.setMiddayReminderEnabled(v);
                await _syncNotifications();
              },
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              enabled: middayReminder,
              leading: const Icon(Icons.wb_sunny_outlined),
              title: Text(tr(ref, 'midday_time')),
              trailing: Text(
                middayTime.format(context),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              onTap: () async {
                final t = await showTimePicker(
                  context: context,
                  initialTime: middayTime,
                );
                if (t != null && mounted) {
                  setState(() => middayTime = t);
                  await prefs.setMiddayReminderTime(t);
                  await _syncNotifications();
                }
              },
            ),
            _section(tr(ref, 'backup')),
            ListTile(
              contentPadding: EdgeInsets.zero,
              enabled: !_busyBackup,
              leading: const Icon(Icons.upload_file_rounded),
              title: Text(tr(ref, 'export_data')),
              subtitle: Text(tr(ref, 'export_sub')),
              onTap: _exportJson,
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              enabled: !_busyBackup,
              leading: const Icon(Icons.download_rounded),
              title: Text(tr(ref, 'import_data')),
              subtitle: Text(tr(ref, 'import_sub')),
              onTap: _importJson,
            ),
          ],
        ),
      ),
    );
  }
}