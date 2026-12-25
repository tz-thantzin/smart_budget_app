import 'package:collection/collection.dart';

import 'package:budget_app/domain/entities/budget_entity.dart';
import 'package:budget_app/domain/entities/enums.dart';
import 'package:budget_app/domain/entities/savings_goal_entity.dart';
import 'package:budget_app/domain/entities/transaction_entity.dart';

class CurrencyTotal {
  const CurrencyTotal({
    required this.currencyCode,
    this.income = 0,
    this.expense = 0,
  });

  final String currencyCode;
  final double income;
  final double expense;

  double get balance => income - expense;

  static List<CurrencyTotal> fromTransactions(
    Iterable<TransactionEntity> transactions,
  ) {
    final byCurrency = groupBy(transactions, (t) => t.currencyCode);
    final mostUsedFirst = byCurrency.keys.toList()
      ..sort((a, b) {
        final byCount = byCurrency[b]!.length.compareTo(byCurrency[a]!.length);
        return byCount != 0 ? byCount : a.compareTo(b);
      });

    return mostUsedFirst.map((code) {
      final items = byCurrency[code]!;
      return CurrencyTotal(
        currencyCode: code,
        income: _sumByType(items, TransactionType.income),
        expense: _sumByType(items, TransactionType.expense),
      );
    }).toList();
  }

  static double _sumByType(
    List<TransactionEntity> transactions,
    TransactionType type,
  ) => transactions
      .where((t) => t.type == type)
      .fold(0, (total, t) => total + t.amount);
}

class DashboardSummaryEntity {
  const DashboardSummaryEntity({
    required this.currencyTotals,
    required this.monthTotals,
    required this.budgets,
    required this.recentTransactions,
    required this.savingsGoals,
  });

  final List<CurrencyTotal> currencyTotals;
  final List<CurrencyTotal> monthTotals;
  final List<BudgetEntity> budgets;
  final List<TransactionEntity> recentTransactions;
  final List<SavingsGoalEntity> savingsGoals;

  CurrencyTotal monthTotalFor(String currencyCode) =>
      monthTotals.firstWhereOrNull((t) => t.currencyCode == currencyCode) ??
      CurrencyTotal(currencyCode: currencyCode);
}
