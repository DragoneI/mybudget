import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/backup/json_backup_service.dart';
import '../../core/format.dart';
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
  bool lock = false;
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
    lock = prefs.biometricLock;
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
    );
  }

  void _soon(String what) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$what : prochaine étape.')),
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
        const SnackBar(content: Text('Échec de l’export JSON.')),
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
        SnackBar(content: Text('Sauvegarde restaurée ($count opérations).')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Fichier JSON invalide ou illisible.')),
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
    final accounts = ref.watch(accountsProvider);
    final cur = ref.watch(currencyProvider);
    final txs = ref.watch(txProvider);
    final mode = ref.watch(themeModeProvider);
    final prefs = ref.read(prefsProvider);

    return HeaderScaffold(
      title: 'Réglages',
      trailing: const ProfileAvatarButton(radius: 20),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          _section('Apparence'),
          AppSegmented<ThemeMode>(
            items: const {
              ThemeMode.system: 'Auto',
              ThemeMode.light: 'Clair',
              ThemeMode.dark: 'Sombre',
            },
            value: mode,
            onChanged: (m) async {
              ref.read(themeModeProvider.notifier).state = m;
              await prefs.setThemeMode(m);
            },
          ),
          _section('Devise'),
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
          _section('Comptes'),
          for (final a in accounts)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: IconTile(icon: a.icon, color: context.accent),
              title: Text(a.name, style: const TextStyle(fontWeight: FontWeight.w600)),
              trailing: Text(
                money(accountBalanceCents(a, txs) / 100.0, cur),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _soon('Nouveau compte'),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Compte'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _soon('Virement entre comptes'),
                  icon: const Icon(Icons.swap_horiz_rounded),
                  label: const Text('Virement'),
                ),
              ),
            ],
          ),
          _section('Sécurité'),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Verrouillage biométrique / PIN'),
            subtitle: const Text('Demandé à chaque lancement'),
            value: lock,
            onChanged: (v) async {
              setState(() => lock = v);
              await prefs.setBiometricLock(v);
            },
          ),
          _section('Rappels quotidiens'),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Rappel du soir (dépenses & bénéfices)'),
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
            title: const Text('Heure du rappel du soir'),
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
            title: const Text('Deuxième rappel (midi / après-midi)'),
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
            title: const Text('Heure du deuxième rappel'),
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
          _section('Sauvegarde'),
          ListTile(
            contentPadding: EdgeInsets.zero,
            enabled: !_busyBackup,
            leading: const Icon(Icons.upload_file_rounded),
            title: const Text('Exporter mes données'),
            subtitle: const Text('Fichier .json (partage local)'),
            onTap: _exportJson,
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            enabled: !_busyBackup,
            leading: const Icon(Icons.download_rounded),
            title: const Text('Importer une sauvegarde'),
            subtitle: const Text('Restaurer un fichier .json'),
            onTap: _importJson,
          ),
        ],
      ),
    );
  }
}