import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models.dart';
import '../../core/providers.dart';
import '../../core/state.dart';
import '../../core/theme.dart';
import '../shell/main_shell.dart';

class OnboardingPage extends ConsumerStatefulWidget {
  const OnboardingPage({super.key});

  @override
  ConsumerState<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends ConsumerState<OnboardingPage> {
  String currency = 'MAD';
  final cash = TextEditingController();

  @override
  void dispose() {
    cash.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    final prefs = ref.read(prefsProvider);
    final repo = ref.read(budgetRepoProvider);

    ref.read(currencyProvider.notifier).state = currency;
    await prefs.setCurrency(currency);

    final raw = cash.text.trim().replaceAll(',', '.');
    final parsed = double.tryParse(raw);
    final initialCashCents = (parsed != null && parsed > 0) ? eurosToCents(parsed) : 0;

    final currentAccounts = ref.read(accountsProvider);
    final updatedAccounts = [
      for (final a in currentAccounts)
        if (a.id == 'cash')
          Account(
            id: a.id,
            name: a.name,
            icon: a.icon,
            initialCents: initialCashCents,
            isArchived: a.isArchived,
          )
        else
          a,
    ];
    ref.read(accountsProvider.notifier).state = updatedAccounts;

    final cashAccount = updatedAccounts.firstWhere((a) => a.id == 'cash');
    await repo.upsertAccount(cashAccount);

    ref.read(onboardingDoneProvider.notifier).state = true;
    await prefs.setOnboardingDone(true);

    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const MainShell()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final keyboardOpen = MediaQuery.of(context).viewInsets.bottom > 0;
    final navPadding = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      backgroundColor: AppColors.navy,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Expanded(
              flex: keyboardOpen ? 2 : 5,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Image.asset(
                        'assets/icon/app_icon.png',
                        width: double.infinity,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const Icon(
                          Icons.account_balance_wallet_rounded,
                          size: 96,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Vos finances, simples et privées',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white70, fontSize: 14),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              flex: keyboardOpen ? 7 : 6,
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: context.sheetColor,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(36)),
                ),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(24, 24, 24, 20 + navPadding),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: (constraints.maxHeight - 44 - navPadding).clamp(0.0, double.infinity),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Configuration rapide',
                                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                                ),
                                const SizedBox(height: 14),
                                Text('Devise principale', style: TextStyle(color: context.muted)),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 8,
                                  children: [
                                    for (final c in const ['USD', 'EUR', 'MAD'])
                                      ChoiceChip(
                                        label: Text(c),
                                        selected: currency == c,
                                        showCheckmark: false,
                                        onSelected: (_) => setState(() => currency = c),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'Solde actuel en espèces (optionnel)',
                                  style: TextStyle(color: context.muted),
                                ),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: cash,
                                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                  decoration: InputDecoration(
                                    hintText: '0.00',
                                    suffixText: currency,
                                    filled: true,
                                    fillColor: context.fieldColor,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(16),
                                      borderSide: BorderSide.none,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),
                            SizedBox(
                              width: double.infinity,
                              height: 52,
                              child: FilledButton(
                                style: FilledButton.styleFrom(
                                  backgroundColor: context.strong,
                                  foregroundColor: Colors.white,
                                  shape: const StadiumBorder(),
                                ),
                                onPressed: _start,
                                child: const Text(
                                  'Commencer',
                                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}