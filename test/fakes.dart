import 'package:budget_app/di/app_providers.dart';
import 'package:budget_app/domain/entities/budget_entity.dart';
import 'package:budget_app/domain/entities/category_entity.dart';
import 'package:budget_app/domain/entities/dashboard_summary_entity.dart';
import 'package:budget_app/domain/entities/enums.dart';
import 'package:budget_app/domain/entities/transaction_entity.dart';
import 'package:budget_app/domain/repositories/budget_repository.dart';
import 'package:budget_app/domain/repositories/category_repository.dart';
import 'package:budget_app/domain/repositories/dashboard_repository.dart';
import 'package:budget_app/domain/repositories/transaction_repository.dart';
import 'package:flutter_riverpod/misc.dart';

class FakeStore
    implements
        TransactionRepository,
        BudgetRepository,
        CategoryRepository,
        DashboardRepository {
  FakeStore({
    List<TransactionEntity> transactions = const [],
    List<BudgetEntity> budgets = const [],
    List<CategoryEntity> categories = const [],
  }) : transactions = [...transactions],
       budgets = [...budgets],
       categories = [...categories];

  final List<TransactionEntity> transactions;
  final List<BudgetEntity> budgets;
  final List<CategoryEntity> categories;

  List<Override> get overrides => [
    transactionRepositoryProvider.overrideWithValue(this),
    budgetRepositoryProvider.overrideWithValue(this),
    categoryRepositoryProvider.overrideWithValue(this),
    dashboardRepositoryProvider.overrideWithValue(this),
  ];

  @override
  Future<List<TransactionEntity>> fetchTransactions() async =>
      [...transactions]..sort((a, b) => b.dateTime.compareTo(a.dateTime));

  @override
  Future<TransactionEntity> addTransaction(TransactionEntity t) async {
    transactions.add(t);
    return t;
  }

  @override
  Future<TransactionEntity> updateTransaction(TransactionEntity t) async {
    transactions[transactions.indexWhere((e) => e.id == t.id)] = t;
    return t;
  }

  @override
  Future<void> deleteTransaction(String id) async =>
      transactions.removeWhere((e) => e.id == id);

  @override
  Future<List<BudgetEntity>> fetchBudgets() async => [...budgets];

  @override
  Future<BudgetEntity> addBudget(BudgetEntity b) async {
    budgets.add(b);
    return b;
  }

  @override
  Future<BudgetEntity> updateBudget(BudgetEntity b) async {
    budgets[budgets.indexWhere((e) => e.id == b.id)] = b;
    return b;
  }

  @override
  Future<void> deleteBudget(String id) async =>
      budgets.removeWhere((e) => e.id == id);

  @override
  Future<List<CategoryEntity>> fetchCategories() async => [...categories];

  @override
  Future<CategoryEntity> addCategory(CategoryEntity c) async {
    categories.add(c);
    return c;
  }

  @override
  Future<CategoryEntity> updateCategory(CategoryEntity c) async {
    categories[categories.indexWhere((e) => e.id == c.id)] = c;
    return c;
  }

  @override
  Future<void> deleteCategory(String id) async =>
      categories.removeWhere((e) => e.id == id);

  @override
  Future<DashboardSummaryEntity> getDashboardSummary() async {
    final all = await fetchTransactions();
    final now = DateTime.now();
    return DashboardSummaryEntity(
      currencyTotals: CurrencyTotal.fromTransactions(all),
      monthTotals: CurrencyTotal.fromTransactions(
        all.where(
          (t) => t.dateTime.year == now.year && t.dateTime.month == now.month,
        ),
      ),
      budgets: budgets,
      recentTransactions: all.take(5).toList(),
      savingsGoals: const [],
    );
  }
}

TransactionEntity transaction(
  String id,
  double amount,
  String currencyCode, {
  TransactionType type = TransactionType.expense,
  String categoryId = '',
  String? title,
  String? note,
  DateTime? date,
}) {
  final dateTime = date ?? DateTime.now();
  return TransactionEntity(
    id: id,
    title: title ?? id,
    amount: amount,
    type: type,
    categoryId: categoryId,
    walletAccountId: 'w1',
    note: note,
    dateTime: dateTime,
    currencyCode: currencyCode,
    createdAt: dateTime,
    updatedAt: dateTime,
  );
}

BudgetEntity budget(
  String id,
  double limit,
  String currencyCode, {
  double spent = 0,
  String? categoryId,
  String? title,
}) {
  final now = DateTime.now();
  return BudgetEntity(
    id: id,
    title: title ?? id,
    amountLimit: limit,
    categoryId: categoryId,
    periodType: BudgetPeriodType.monthly,
    startDate: now.subtract(const Duration(days: 1)),
    endDate: now.add(const Duration(days: 29)),
    spentAmount: spent,
    alertThresholdPercent: 0.8,
    rolloverEnabled: true,
    currencyCode: currencyCode,
  );
}
