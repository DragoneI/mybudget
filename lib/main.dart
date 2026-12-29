import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/database/app_database.dart';
import 'core/database/budget_repository.dart';
import 'core/i18n.dart';
import 'core/models.dart';
import 'core/notifications/reminder_service.dart';
import 'core/prefs.dart';
import 'core/providers.dart';
import 'core/state.dart';
import 'core/theme.dart';
import 'core/widgets/video_splash_screen.dart';
import 'features/onboarding/onboarding_page.dart';
import 'features/onboarding/tutorial_page.dart';
import 'features/shell/main_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  await initializeDateFormatting('fr_FR');

  final sp = await SharedPreferences.getInstance();
  final prefs = AppPrefs(sp);
  final initialLocale = AppLocale.fromCode(sp.getString('app_locale'));
  final tutorialDone = sp.getBool(kTutorialDoneKey) ?? false;

  final db = AppDatabase();
  final repo = BudgetRepository(db);
  await repo.seedDefaultsIfEmpty();

  final initialCategories = await repo.loadCategories();
  final initialTxs = await repo.loadTransactions();

  runApp(
    ProviderScope(
      overrides: [
        userNameProvider.overrideWith((ref) => prefs.userName),
        avatarPathProvider.overrideWith((ref) => prefs.avatarPath),
        prefsProvider.overrideWithValue(prefs),
        budgetRepoProvider.overrideWithValue(repo),
        localeProvider.overrideWith((ref) => initialLocale),
        themeModeProvider.overrideWith((ref) => prefs.themeMode),
        currencyProvider.overrideWith((ref) => prefs.currency),
        onboardingDoneProvider.overrideWith((ref) => prefs.onboardingDone),
        tutorialDoneProvider.overrideWith((ref) => tutorialDone),
        categoriesProvider.overrideWith((ref) => initialCategories),
      ],
      child: MyBudgetApp(initialTxs: initialTxs),
    ),
  );

  try {
    await ReminderService.instance.syncReminders(
      eveningEnabled: prefs.reminderEnabled,
      eveningTime: prefs.reminderTime,
      middayEnabled: prefs.middayReminderEnabled,
      middayTime: prefs.middayReminderTime,
      userName: prefs.userName,
      lang: initialLocale,
    );
  } catch (e) {
    debugPrint('Erreur rappels : $e');
  }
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
    final tutorialDone = ref.watch(tutorialDoneProvider);
    final appLocale = ref.watch(localeProvider);

    return MaterialApp(
      title: tr(ref, 'app_title'),
      debugShowCheckedModeBanner: false,
      locale: appLocale.locale,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: mode,
      builder: (context, child) {
        final dark = Theme.of(context).brightness == Brightness.dark;
        return Directionality(
          textDirection: appLocale.isRtl ? TextDirection.rtl : TextDirection.ltr,
          child: AnnotatedRegion<SystemUiOverlayStyle>(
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
          ),
        );
      },
      home: _AppEntryGate(
        child: done
            ? const MainShell()
            : (tutorialDone ? const OnboardingPage() : const TutorialPage()),
      ),
    );
  }
}

class _AppEntryGate extends StatefulWidget {
  const _AppEntryGate({required this.child});
  final Widget child;

  @override
  State<_AppEntryGate> createState() => _AppEntryGateState();
}

class _AppEntryGateState extends State<_AppEntryGate> {
  bool _showSplash = true;

  @override
  Widget build(BuildContext context) {
    if (_showSplash) {
      return VideoSplashScreen(
        onFinished: () {
          if (mounted) setState(() => _showSplash = false);
        },
      );
    }
    return widget.child;
  }
}