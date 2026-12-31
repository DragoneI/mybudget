import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/ads/ad_service.dart';
import '../../core/ads/banner_ad_bar.dart';
import '../../core/providers.dart';
import '../../core/theme.dart';
import '../add/add_transaction_sheet.dart';
import '../analysis/analysis_page.dart';
import '../categories/categories_page.dart';
import '../home/home_page.dart';
import '../settings/settings_page.dart';
import '../transactions/transactions_page.dart';

final shellTabIndexProvider = StateProvider<int>((ref) => 0);

class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell>
    with WidgetsBindingObserver {
  static const _icons = [
    Icons.home_rounded,
    Icons.bar_chart_rounded,
    Icons.swap_horiz_rounded,
    Icons.layers_rounded,
    Icons.person_rounded,
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      AdService.instance.onAppPaused();
    } else if (state == AppLifecycleState.resumed) {
      final onboardingDone = ref.read(prefsProvider).onboardingDone;
      AdService.instance.onAppResumed(onboardingDone: onboardingDone);
    }
  }

  @override
  Widget build(BuildContext context) {
    final index = ref.watch(shellTabIndexProvider);

    return Scaffold(
      body: IndexedStack(
        index: index,
        children: const [
          HomePage(),
          AnalysisPage(),
          TransactionsPage(),
          CategoriesPage(),
          SettingsPage(),
        ],
      ),
      floatingActionButton: (index == 0 || index == 2)
          ? FloatingActionButton(
              backgroundColor: context.strong,
              foregroundColor: Colors.white,
              onPressed: () => showAddTransactionSheet(context),
              child: const Icon(Icons.add_rounded, size: 30),
            )
          : null,
      bottomNavigationBar: Container(
        color: context.sheetColor,
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const BannerAdBar(),
              const SizedBox(height: 6),
              Container(
                height: 64,
                decoration: BoxDecoration(
                  color: context.isDark
                      ? AppColors.navy
                      : const Color(0xFFE2E8F0),
                  borderRadius: BorderRadius.circular(32),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    for (var i = 0; i < _icons.length; i++)
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () =>
                            ref.read(shellTabIndexProvider.notifier).state = i,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: index == i
                                ? context.strong
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Icon(
                            _icons[i],
                            color: index == i ? Colors.white : context.ink,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}