import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'database/budget_repository.dart';
import 'prefs.dart';

final prefsProvider = Provider<AppPrefs>((ref) {
  throw UnimplementedError('prefsProvider must be overridden in main()');
});

final budgetRepoProvider = Provider<BudgetRepository>((ref) {
  throw UnimplementedError('budgetRepoProvider must be overridden in main()');
});

final userNameProvider = StateProvider<String>((ref) => '');
final avatarPathProvider = StateProvider<String?>((ref) => null);