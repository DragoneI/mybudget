import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/database/app_database.dart';
import 'core/database/budget_repository.dart';
import 'core/models.dart';
import 'core/prefs.dart';
import 'core/providers.dart';
import 'core/state.dart';
import 'core/theme.dart';
import 'features/onboarding/onboarding_page.dart';
import 'features/shell/main_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  await initializeDateFormatting('fr_FR');

  final sp = await SharedPreferences.getInstance();
  final prefs = AppPrefs(sp);

  final db = AppDatabase();
  final repo = BudgetRepository(db);
  await repo.seedDefaultsIfEmpty();

  final initialAccounts = await repo.loadAccounts();
  final initialCategories = await repo.loadCategories();
  final initialTxs = await repo.loadTransactions();

  runApp(
    ProviderScope(
      overrides: [
        userNameProvider.overrideWith((ref) => prefs.userName),
        avatarPathProvider.overrideWith((ref) => prefs.avatarPath),
        prefsProvider.overrideWithValue(prefs),
        budgetRepoProvider.overrideWithValue(repo),
        themeModeProvider.overrideWith((ref) => prefs.themeMode),
        currencyProvider.overrideWith((ref) => prefs.currency),
        onboardingDoneProvider.overrideWith((ref) => prefs.onboardingDone),
        accountsProvider.overrideWith((ref) => initialAccounts),
        categoriesProvider.overrideWith((ref) => initialCategories),
      ],
      child: MyBudgetApp(initialTxs: initialTxs),
    ),
  );
}

class MyBudgetApp extends ConsumerStatefulWidget {
  const MyBudgetApp({super.key, required this.initialTxs});
  final List<Tx> initialTxs;

  @override
  ConsumerState<MyBudgetApp> createState() => _MyBudgetAppState();
}

class _MyBudgetAppState extends ConsumerState<MyBudgetApp> {
  bool _seeded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_seeded) {
      _seeded = true;
      Future.microtask(() {
        ref.read(txProvider.notifier).setAll(widget.initialTxs);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final mode = ref.watch(themeModeProvider);
    final done = ref.watch(onboardingDoneProvider);

    return MaterialApp(
      title: 'myBudget',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: mode,
      builder: (context, child) {
        final dark = Theme.of(context).brightness == Brightness.dark;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.light,
            statusBarBrightness: Brightness.dark,
            systemNavigationBarColor: Colors.transparent,
            systemNavigationBarDividerColor: Colors.transparent,
            systemNavigationBarContrastEnforced: false,
            systemNavigationBarIconBrightness: dark ? Brightness.light : Brightness.dark,
          ),
          child: child!,
        );
      },
      home: done ? const MainShell() : const OnboardingPage(),
    );
  }
}