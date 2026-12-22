import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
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
  // Ces réglages seront branchés en phase 2 (local_auth, notifications, SharedPreferences).
  bool lock = false;
  bool reminder = true;
  TimeOfDay time = const TimeOfDay(hour: 20, minute: 0);

  void _soon(String what) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$what : disponible avec la prochaine étape.')),
    );
  }

  Widget _section(String title) => Padding(
        padding: const EdgeInsets.only(top: 22, bottom: 8),
        child: Text(title, style: TextStyle(color: context.muted, fontWeight: FontWeight.w600)),
      );

  @override
  Widget build(BuildContext context) {
    final accounts = ref.watch(accountsProvider);
    final cur = ref.watch(currencyProvider);
    final txs = ref.watch(txProvider);
    final mode = ref.watch(themeModeProvider);

    return HeaderScaffold(
      title: 'Réglages',
      trailing: const ProfileAvatarButton(radius: 20),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          _section('Apparence'),
          AppSegmented<ThemeMode>(
            items: const {ThemeMode.system: 'Auto', ThemeMode.light: 'Clair', ThemeMode.dark: 'Sombre'},
            value: mode,
            onChanged: (m) => ref.read(themeModeProvider.notifier).state = m,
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
                  onSelected: (_) => ref.read(currencyProvider.notifier).state = c,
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
            onChanged: (v) => setState(() => lock = v),
          ),
          _section('Rappel quotidien'),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Me rappeler de saisir mes dépenses'),
            value: reminder,
            onChanged: (v) => setState(() => reminder = v),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            enabled: reminder,
            leading: const Icon(Icons.schedule_rounded),
            title: const Text('Heure du rappel'),
            trailing: Text(time.format(context), style: const TextStyle(fontWeight: FontWeight.w600)),
            onTap: () async {
              final t = await showTimePicker(context: context, initialTime: time);
              if (t != null && mounted) setState(() => time = t);
            },
          ),
          _section('Sauvegarde'),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.upload_file_rounded),
            title: const Text('Exporter mes données'),
            subtitle: const Text('Fichier .json ou .db'),
            onTap: () => _soon('Export'),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.download_rounded),
            title: const Text('Importer une sauvegarde'),
            onTap: () => _soon('Import'),
          ),
        ],
      ),
    );
  }
}