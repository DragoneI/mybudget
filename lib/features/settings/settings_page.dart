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
  }

  Future<void> _syncNotifications() async {
    final userName = ref.read(userNameProvider);
    await ReminderService.instance.syncReminders(
      eveningEnabled: eveningReminder,
      eveningTime: eveningTime,
      middayEnabled: middayReminder,
      middayTime: middayTime,
      userName: userName,
      askExactAlarm: true,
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
    final cur = ref.watch(currencyProvider);
    final mode = ref.watch(themeModeProvider);
    final currentLocale = ref.watch(localeProvider);
    final prefs = ref.read(prefsProvider);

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
              children: [
                for (final c in const ['MAD', 'EUR', 'USD'])
                  ChoiceChip(
                    label: Text(c),
                    selected: cur == c,
                    showCheckmark: false,
                    onSelected: (_) async {
                      ref.read(currencyProvider.notifier).state = c;
                      await prefs.setCurrency(c);
                    },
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