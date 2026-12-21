import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mybudget/features/shell/main_shell.dart';

void main() {
  testWidgets('MainShell renders smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MainShell(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Bonjour'), findsOneWidget);
  });
}