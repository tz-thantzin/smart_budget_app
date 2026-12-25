import 'package:budget_app/core/utils/formatters.dart';
import 'package:budget_app/domain/entities/dashboard_summary_entity.dart';
import 'package:budget_app/domain/entities/enums.dart';
import 'package:budget_app/presentation/viewmodels/budget_viewmodel.dart';
import 'package:budget_app/presentation/viewmodels/reports_viewmodel.dart';
import 'package:budget_app/presentation/viewmodels/transaction_viewmodel.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<ProviderContainer> containerWith(FakeStore store) async {
    SharedPreferences.setMockInitialValues({'currency_code': 'THB'});
    final container = ProviderContainer(overrides: store.overrides);
    addTearDown(container.dispose);
    return container;
  }

  group('CurrencyTotal', () {
    test('keeps each currency separate, most used first', () {
      final totals = CurrencyTotal.fromTransactions([
        transaction('rent', 450000, 'MMK'),
        transaction('lunch', 80, 'THB'),
        transaction('train', 45, 'THB'),
        transaction('salary', 30000, 'THB', type: TransactionType.income),
      ]);

      expect(totals.map((t) => t.currencyCode), ['THB', 'MMK']);
      expect(totals.first.expense, 125);
      expect(totals.first.balance, 29875);
      expect(totals.last.expense, 450000);
    });
  });

  group('Formatters', () {
    test('shows kyat without decimals and baht with two', () {
      expect(
        Formatters.currency(450000, currencyCode: 'MMK'),
        'Ks\u00A0450,000',
      );
      expect(Formatters.currency(1250.5, currencyCode: 'THB'), '฿1,250.50');
    });

    test('parses grouped, Myanmar and Thai digits', () {
      expect(Formatters.parseAmount('1,250.50'), 1250.5);
      expect(Formatters.parseAmount('၄၅၀၀၀၀'), 450000);
      expect(Formatters.parseAmount('๑๒๐'), 120);
      expect(Formatters.parseAmount(''), isNull);
    });
  });

  group('AmountInputFormatter', () {
    TextEditingValue type(String text, {int? cursor}) =>
        AmountInputFormatter().formatEditUpdate(
          const TextEditingValue(text: 'old'),
          TextEditingValue(
            text: text,
            selection: TextSelection.collapsed(offset: cursor ?? text.length),
          ),
        );

    test('groups thousands while typing', () {
      expect(type('450000').text, '450,000');
      expect(type('၄၅၀၀၀၀').text, '450,000');
      expect(type('1250.5').text, '1,250.5');
      expect(type('12a').text, 'old');
    });

    test('keeps the cursor next to the same digit', () {
      expect(type('1234', cursor: 1).selection.end, 1);
      expect(type('1,2345', cursor: 5).selection.end, 5);
    });
  });

  group('Transactions', () {
    test('saves the chosen currency and defaults to the setting', () async {
      final store = FakeStore();
      final container = await containerWith(store);
      final viewModel = container.read(
        transactionListViewModelProvider.notifier,
      );
      await container.read(reportsViewModelProvider.future);

      await viewModel.addTransaction(
        title: 'Family',
        amount: 300000,
        type: TransactionType.expense,
        walletAccountId: 'w1',
        currencyCode: 'MMK',
      );
      await viewModel.addTransaction(
        title: 'Lunch',
        amount: 80,
        type: TransactionType.expense,
        walletAccountId: 'w1',
      );

      expect(store.transactions.map((t) => t.currencyCode), ['MMK', 'THB']);
    });

    test('copyWith can clear a note', () {
      final original = transaction('a', 1, 'THB', note: 'old');
      expect(original.copyWith(note: null).note, isNull);
      expect(original.copyWith(title: 'b').note, 'old');
    });
  });

  group('Budgets', () {
    test('only count spending in their own currency', () async {
      final container = await containerWith(
        FakeStore(
          transactions: [
            transaction('lunch', 80, 'THB'),
            transaction('family', 300000, 'MMK'),
          ],
          budgets: [budget('baht', 1000, 'THB'), budget('kyat', 500000, 'MMK')],
        ),
      );

      final budgets = await container.read(budgetViewModelProvider.future);
      expect(budgets.map((b) => b.spentAmount), [80, 300000]);
    });

    test('renew on calendar days, weeks and months', () {
      final saturday = DateTime(2028, 2, 5, 18, 30);
      final monthly = budget('m', 1, 'THB').forPeriodOn(saturday);
      expect(monthly.startDate, DateTime(2028, 2));
      expect(monthly.endDate, DateTime(2028, 2, 29));

      final weekly = budget(
        'w',
        1,
        'THB',
      ).copyWith(periodType: BudgetPeriodType.weekly).forPeriodOn(saturday);
      expect(weekly.startDate, DateTime(2028, 1, 31));
      expect(weekly.endDate, DateTime(2028, 2, 6));

      final daily = budget(
        'd',
        1,
        'THB',
      ).copyWith(periodType: BudgetPeriodType.daily).forPeriodOn(saturday);
      expect(daily.startDate, DateTime(2028, 2, 5));
      expect(daily.endDate, DateTime(2028, 2, 5));
    });

    test('an old budget only counts spending from this month', () async {
      final now = DateTime.now();
      final container = await containerWith(
        FakeStore(
          transactions: [
            transaction('now', 80, 'THB'),
            transaction(
              'before',
              500,
              'THB',
              date: DateTime(now.year, now.month, 0),
            ),
          ],
          budgets: [
            budget('old', 1000, 'THB').copyWith(
              startDate: DateTime(2025),
              endDate: DateTime(2025, 1, 31),
            ),
          ],
        ),
      );
      final budgets = await container.read(budgetViewModelProvider.future);
      expect(budgets.single.spentAmount, 80);
      expect(budgets.single.startDate, DateTime(now.year, now.month));
    });

    test('alert ignores budgets in another currency', () {
      final budgets = [budget('kyat', 100, 'MMK', spent: 100)];
      expect(budgetNeedingAlert(budgets, transaction('a', 1, 'THB')), isNull);
      expect(
        budgetNeedingAlert(budgets, transaction('a', 1, 'MMK'))?.id,
        'kyat',
      );
    });
  });

  group('Reports', () {
    test('switch currency and refresh after a new transaction', () async {
      final container = await containerWith(
        FakeStore(
          transactions: [
            transaction('lunch', 80, 'THB'),
            transaction('dinner', 120, 'THB'),
            transaction('family', 300000, 'MMK'),
          ],
        ),
      );

      var report = await container.read(reportsViewModelProvider.future);
      expect(report.currencyCode, 'THB');
      expect(report.selectedTotal.expense, 200);
      expect(report.currencyTotals.last.expense, 300000);

      container.read(reportFilterProvider.notifier).changeCurrency('MMK');
      await container
          .read(transactionListViewModelProvider.notifier)
          .addTransaction(
            title: 'Medicine',
            amount: 50000,
            type: TransactionType.expense,
            walletAccountId: 'w1',
            currencyCode: 'MMK',
          );

      report = await container.read(reportsViewModelProvider.future);
      expect(report.currencyCode, 'MMK');
      expect(report.selectedTotal.expense, 350000);
      expect(report.transactions, hasLength(2));
    });

    test('previous month from the 31st lands on the month before', () async {
      final container = await containerWith(FakeStore());
      final filter = container.read(reportFilterProvider.notifier)
        ..setReferenceDate(DateTime(2026, 12, 31))
        ..shiftPeriod(-1);

      var report = await container.read(reportsViewModelProvider.future);
      expect(report.periodStart, DateTime(2026, 11));
      expect(report.periodEnd, DateTime(2026, 11, 30));

      filter
        ..setReferenceDate(DateTime(2026, 1, 31))
        ..shiftPeriod(1);
      report = await container.read(reportsViewModelProvider.future);
      expect(report.periodStart, DateTime(2026, 2));
      expect(report.chartBuckets, hasLength(28));
    });
  });
}
