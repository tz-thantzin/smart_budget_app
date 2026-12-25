import 'package:budget_app/main.dart';
import 'package:budget_app/router/app_router.dart';
import 'package:budget_app/router/app_routes.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';

void main() {
  Future<void> openApp(WidgetTester tester, FakeStore store) async {
    SharedPreferences.setMockInitialValues({'currency_code': 'THB'});
    tester.view
      ..physicalSize = const Size(390 * 3, 844 * 3)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(overrides: store.overrides, child: const BudgetApp()),
    );
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpAndSettle();
  }

  testWidgets('adds a kyat expense while baht is the default', (tester) async {
    final store = FakeStore(transactions: [transaction('Lunch', 80, 'THB')]);
    await openApp(tester, store);
    expect(find.text('Thai baht'), findsOneWidget);

    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '300,000');
    await tester.tap(find.text('Ks MMK'));
    await tester.pump();
    await tester.tap(find.text('Save Transaction'));
    await tester.pumpAndSettle();

    expect(store.transactions.last.currencyCode, 'MMK');
    expect(store.transactions.last.amount, 300000);
    expect(find.text('Myanmar kyat'), findsOneWidget);
  });

  testWidgets('rejects an empty amount', (tester) async {
    final store = FakeStore();
    await openApp(tester, store);
    GoRouter.of(rootNavigatorKey.currentContext!)
        .push(AppRoutes.addTransaction);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Save Transaction'));
    await tester.pumpAndSettle();

    expect(store.transactions, isEmpty);
    expect(find.text('Enter an amount above 0'), findsOneWidget);
  });
}
