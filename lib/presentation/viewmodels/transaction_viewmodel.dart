import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:budget_app/core/constants/app_constants.dart';
import 'package:budget_app/core/constants/app_currency.dart';
import 'package:budget_app/core/utils/id_generator.dart';
import 'package:budget_app/di/app_providers.dart';
import 'package:budget_app/domain/entities/category_entity.dart';
import 'package:budget_app/domain/entities/dashboard_summary_entity.dart';
import 'package:budget_app/domain/entities/enums.dart';
import 'package:budget_app/domain/entities/transaction_entity.dart';
import 'package:budget_app/presentation/viewmodels/budget_viewmodel.dart';
import 'package:budget_app/presentation/viewmodels/dashboard_viewmodel.dart';
import 'package:budget_app/presentation/viewmodels/reports_viewmodel.dart';
import 'package:budget_app/presentation/viewmodels/settings_viewmodel.dart';

final transactionListViewModelProvider =
    AsyncNotifierProvider<TransactionListViewModel, List<TransactionEntity>>(
      TransactionListViewModel.new,
    );

final usedCurrenciesProvider = Provider<List<AppCurrency>>((ref) {
  final transactions =
      ref.watch(transactionListViewModelProvider).value ?? const [];
  return [
    for (final total in CurrencyTotal.fromTransactions(transactions))
      AppCurrency.fromCode(total.currencyCode),
  ];
});

final currencyOptionsProvider = Provider<List<AppCurrency>>((ref) {
  return {
    AppCurrency.fromCode(ref.watch(currentCurrencyCodeProvider)),
    ...ref.watch(usedCurrenciesProvider),
    ...AppCurrency.values,
  }.toList();
});

class TransactionListViewModel extends AsyncNotifier<List<TransactionEntity>> {
  @override
  Future<List<TransactionEntity>> build() async {
    return ref.read(getTransactionsUseCaseProvider).call();
  }

  Future<TransactionEntity> addTransaction({
    required String title,
    required double amount,
    required TransactionType type,
    String? categoryId,
    required String walletAccountId,
    String? note,
    DateTime? dateTime,
    String? currencyCode,
  }) async {
    final now = DateTime.now();
    final String code = currencyCode ?? ref.read(currentCurrencyCodeProvider);
    final txn = TransactionEntity(
      id: newId(),
      title: title,
      amount: amount,
      type: type,
      categoryId: categoryId ?? '',
      walletAccountId: walletAccountId,
      note: note,
      dateTime: dateTime ?? now,
      currencyCode: code.isEmpty ? AppConstants.defaultCurrency : code,
      createdAt: now,
      updatedAt: now,
    );
    await ref.read(addTransactionUseCaseProvider).call(txn);
    await _refresh();
    return txn;
  }

  Future<void> updateTransaction(TransactionEntity transaction) async {
    await ref.read(updateTransactionUseCaseProvider).call(transaction);
    await _refresh();
  }

  Future<void> deleteTransaction(String id) async {
    await ref.read(deleteTransactionUseCaseProvider).call(id);
    await _refresh();
  }

  Future<void> _refresh() async {
    state = AsyncData(await ref.read(getTransactionsUseCaseProvider).call());
    ref.invalidate(dashboardViewModelProvider);
    ref.invalidate(budgetViewModelProvider);
    ref.invalidate(reportsViewModelProvider);
  }
}

List<CategoryEntity> categoriesForType(
  List<CategoryEntity> all,
  TransactionType type,
) => all.where((c) => c.type == type).toList();

List<TransactionEntity> filterAndSortTransactions(
  List<TransactionEntity> items, {
  required String query,
  required bool onlyExpense,
  required DateTime? selectedDate,
  required String? currencyCode,
}) {
  final normalizedQuery = query.trim().toLowerCase();
  return items
      .where(
        (e) =>
            e.title.toLowerCase().contains(normalizedQuery) &&
            (!onlyExpense || e.type == TransactionType.expense) &&
            (selectedDate == null ||
                isSameCalendarDay(e.dateTime, selectedDate)) &&
            (currencyCode == null || e.currencyCode == currencyCode),
      )
      .toList()
    ..sort((a, b) => b.dateTime.compareTo(a.dateTime));
}

bool isSameCalendarDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;
