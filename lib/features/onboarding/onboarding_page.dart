import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/i18n.dart';
import '../../core/models.dart';
import '../../core/providers.dart';
import '../../core/state.dart';
import '../../core/theme.dart';
import '../shell/main_shell.dart';

class _OnboardingCurrency {
  const _OnboardingCurrency(this.code, this.symbol, this.label);

  final String code;
  final String symbol;
  final String label;
}

const List<_OnboardingCurrency> _kOnboardingCurrencies = [
  _OnboardingCurrency('USD', r'$', 'US Dollar'),
  _OnboardingCurrency('EUR', '€', 'Euro'),
  _OnboardingCurrency('GBP', '£', 'British Pound'),
  _OnboardingCurrency('MAD', 'MAD', 'Moroccan Dirham'),
  _OnboardingCurrency('CAD', r'CA$', 'Canadian Dollar'),
  _OnboardingCurrency('AUD', r'A$', 'Australian Dollar'),
  _OnboardingCurrency('CHF', 'CHF', 'Swiss Franc'),
  _OnboardingCurrency('JPY', '¥', 'Japanese Yen'),
  _OnboardingCurrency('CNY', '¥', 'Chinese Yuan'),
  _OnboardingCurrency('RUB', '₽', 'Russian Ruble'),
  _OnboardingCurrency('AED', 'AED', 'UAE Dirham'),
  _OnboardingCurrency('SAR', 'SAR', 'Saudi Riyal'),
  _OnboardingCurrency('DZD', 'DZD', 'Algerian Dinar'),
  _OnboardingCurrency('TND', 'TND', 'Tunisian Dinar'),
  _OnboardingCurrency('EGP', 'EGP', 'Egyptian Pound'),
  _OnboardingCurrency('INR', '₹', 'Indian Rupee'),
  _OnboardingCurrency('BRL', r'R$', 'Brazilian Real'),
  _OnboardingCurrency('MXN', r'MX$', 'Mexican Peso'),
  _OnboardingCurrency('TRY', '₺', 'Turkish Lira'),
  _OnboardingCurrency('KRW', '₩', 'South Korean Won'),
];

const Set<String> _kPinnedBase = {'USD', 'EUR', 'GBP'};
const String _kFourthCurrencySlotKey = 'custom_fourth_currency_slot';

class OnboardingPage extends ConsumerStatefulWidget {
  const OnboardingPage({super.key});

  @override
  ConsumerState<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends ConsumerState<OnboardingPage> {
  String currency = 'USD';
  String fourthSlot = 'MAD';
  final cash = TextEditingController();

  @override
  void dispose() {
    cash.dispose();
    super.dispose();
  }

  Future<void> _selectCurrency(String code) async {
    final upper = code.trim().toUpperCase();
    setState(() {
      currency = upper;
      if (!_kPinnedBase.contains(upper)) {
        fourthSlot = upper;
      }
    });
    if (!_kPinnedBase.contains(upper)) {
      final sp = await SharedPreferences.getInstance();
      await sp.setString(_kFourthCurrencySlotKey, upper);
    }
  }

  Future<void> _openCurrencyPicker() async {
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
                        tr(ref, 'main_currency'),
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
                  itemCount: _kOnboardingCurrencies.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final item = _kOnboardingCurrencies[i];
                    final selected = item.code == currency;
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: context.fieldColor,
                        child: Text(
                          item.symbol,
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                      ),
                      title: Text('${item.code} — ${item.label}'),
                      trailing: selected ? const Icon(Icons.check_rounded) : null,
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
      await _selectCurrency(picked);
    }
  }

  Future<void> _start() async {
    final prefs = ref.read(prefsProvider);

    ref.read(currencyProvider.notifier).state = currency;
    await prefs.setCurrency(currency);

    final raw = cash.text.trim().replaceAll(',', '.');
    final parsed = double.tryParse(raw);
    final initialCashCents = (parsed != null && parsed > 0) ? eurosToCents(parsed) : 0;

    if (initialCashCents > 0) {
      final categories = ref.read(categoriesProvider);
      final incomeCatId = categories.any((c) => c.id == 'salary')
          ? 'salary'
          : categories.firstWhere((c) => c.type == TxType.income).id;
      final initialTx = Tx(
        id: 'init_${DateTime.now().microsecondsSinceEpoch}',
        amountCents: initialCashCents,
        type: TxType.income,
        categoryId: incomeCatId,
        date: DateTime.now(),
        note: 'Initial balance',
      );
      await ref.read(txProvider.notifier).add(initialTx);
    }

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
    final visibleCurrencies = <String>['USD', 'EUR', 'GBP', fourthSlot];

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
                    Text(
                      tr(ref, 'onboarding_tagline'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white70, fontSize: 14),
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
                                Text(
                                  tr(ref, 'quick_setup'),
                                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                                ),
                                const SizedBox(height: 14),
                                Text(tr(ref, 'main_currency'), style: TextStyle(color: context.muted)),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    for (final c in visibleCurrencies)
                                      ChoiceChip(
                                        label: Text(c),
                                        selected: currency == c,
                                        showCheckmark: false,
                                        onSelected: (_) => _selectCurrency(c),
                                      ),
                                    ActionChip(
                                      avatar: const Icon(Icons.add_rounded, size: 18),
                                      label: const Text('+'),
                                      onPressed: _openCurrencyPicker,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  tr(ref, 'starting_balance'),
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
                                child: Text(
                                  tr(ref, 'get_started'),
                                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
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