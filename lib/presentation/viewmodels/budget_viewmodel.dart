import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:budget_app/core/constants/app_constants.dart';
import 'package:budget_app/core/utils/id_generator.dart';
import 'package:budget_app/di/app_providers.dart';
import 'package:budget_app/domain/entities/budget_entity.dart';
import 'package:budget_app/domain/entities/category_entity.dart';
import 'package:budget_app/domain/entities/enums.dart';
import 'package:budget_app/domain/entities/transaction_entity.dart';
import 'package:budget_app/presentation/viewmodels/dashboard_viewmodel.dart';
import 'package:budget_app/presentation/viewmodels/settings_viewmodel.dart';

final budgetViewModelProvider =
    AsyncNotifierProvider<BudgetViewModel, List<BudgetEntity>>(
      BudgetViewModel.new,
    );

class BudgetViewModel extends AsyncNotifier<List<BudgetEntity>> {
  @override
  Future<List<BudgetEntity>> build() async {
    return _fetchBudgetsWithSpentAmounts();
  }

  Future<void> addBudget({
    required String title,
    required double amountLimit,
    required BudgetPeriodType periodType,
    String? categoryId,
    String? currencyCode,
  }) async {
    final now = DateTime.now();
    final String code = currencyCode ?? ref.read(currentCurrencyCodeProvider);
    final budget = BudgetEntity(
      id: newId(),
      title: title,
      amountLimit: amountLimit,
      categoryId: categoryId,
      periodType: periodType,
      startDate: periodType.startOn(now),
      endDate: periodType.endOn(now),
      spentAmount: 0,
      alertThresholdPercent: 0.8,
      rolloverEnabled: true,
      currencyCode: code.isEmpty ? AppConstants.defaultCurrency : code,
    );
    await ref.read(addBudgetUseCaseProvider).call(budget);
    await _refresh();
  }

  Future<void> updateBudget(BudgetEntity budget) async {
    await ref.read(updateBudgetUseCaseProvider).call(budget);
    await _refresh();
  }

  Future<void> deleteBudget(String id) async {
    await ref.read(deleteBudgetUseCaseProvider).call(id);
    await _refresh();
  }

  Future<void> _refresh() async {
    state = AsyncData(await _fetchBudgetsWithSpentAmounts());
    ref.invalidate(dashboardViewModelProvider);
  }

  Future<List<BudgetEntity>> _fetchBudgetsWithSpentAmounts() async {
    final budgets = await ref.read(getBudgetsUseCaseProvider).call();
    final transactions = await ref.read(getTransactionsUseCaseProvider).call();

    final now = DateTime.now();

    return budgets.map((stored) {
      final budget = stored.forPeriodOn(now);
      final spentAmount = transactions
          .where((transaction) => _appliesToBudget(transaction, budget))
          .fold<double>(0, (total, transaction) => total + transaction.amount);
      return budget.copyWith(spentAmount: spentAmount);
    }).toList();
  }
}

BudgetEntity? budgetNeedingAlert(
  List<BudgetEntity> budgets,
  TransactionEntity transaction,
) {
  return budgets
      .where((b) => b.needsAlert && _appliesToBudget(transaction, b))
      .sorted((a, b) => b.usagePercent.compareTo(a.usagePercent))
      .firstOrNull;
}

bool _appliesToBudget(TransactionEntity transaction, BudgetEntity budget) {
  if (transaction.type != TransactionType.expense) return false;
  if (transaction.currencyCode != budget.currencyCode) return false;

  final transactionDate = _dateOnly(transaction.dateTime);
  if (transactionDate.isBefore(_dateOnly(budget.startDate))) return false;
  if (transactionDate.isAfter(_dateOnly(budget.endDate))) return false;

  final budgetCategoryId = budget.categoryId;
  if (budgetCategoryId == null || budgetCategoryId.isEmpty) return true;

  return transaction.categoryId == budgetCategoryId;
}

DateTime _dateOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);

List<CategoryEntity> expenseCategories(List<CategoryEntity> all) =>
    all.where((c) => c.type == TransactionType.expense).toList();
