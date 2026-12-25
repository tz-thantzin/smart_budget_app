import 'package:budget_app/domain/entities/dashboard_summary_entity.dart';
import 'package:budget_app/domain/repositories/dashboard_repository.dart';
import 'package:budget_app/data/datasources/local_database_datasource.dart';
import 'package:budget_app/data/datasources/local_memory_datasource.dart';

class DashboardRepositoryImpl implements DashboardRepository {
  DashboardRepositoryImpl(this._dataSource, this._databaseDataSource);
  final LocalMemoryDataSource _dataSource;
  final LocalDatabaseDataSource _databaseDataSource;

  static const _recentTransactionCount = 5;

  @override
  Future<DashboardSummaryEntity> getDashboardSummary() async {
    final transactions = await _databaseDataSource.fetchTransactions();
    final now = DateTime.now();

    return DashboardSummaryEntity(
      currencyTotals: CurrencyTotal.fromTransactions(transactions),
      monthTotals: CurrencyTotal.fromTransactions(
        transactions.where(
          (t) => t.dateTime.year == now.year && t.dateTime.month == now.month,
        ),
      ),
      budgets: await _databaseDataSource.fetchBudgets(),
      recentTransactions: transactions.take(_recentTransactionCount).toList(),
      savingsGoals: _dataSource.savingsGoals,
    );
  }
}
