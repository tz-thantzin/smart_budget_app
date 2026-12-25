import 'package:budget_app/di/app_providers.dart';
import 'package:budget_app/domain/entities/category_entity.dart';
import 'package:budget_app/domain/entities/dashboard_summary_entity.dart';
import 'package:budget_app/domain/entities/enums.dart';
import 'package:budget_app/domain/entities/transaction_entity.dart';
import 'package:budget_app/presentation/viewmodels/settings_viewmodel.dart';
import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ReportChartBucket {
  const ReportChartBucket({
    required this.date,
    required this.expense,
    required this.income,
  });

  final DateTime date;
  final double expense;
  final double income;
}

class ReportCategorySpend {
  const ReportCategorySpend({
    required this.category,
    required this.amount,
    required this.share,
  });

  final CategoryEntity? category;
  final double amount;
  final double share;
}

class ReportFilter {
  const ReportFilter({
    required this.periodType,
    required this.referenceDate,
    this.currencyCode,
  });

  final ReportPeriodType periodType;
  final DateTime referenceDate;
  final String? currencyCode;

  ReportFilter copyWith({
    ReportPeriodType? periodType,
    DateTime? referenceDate,
    String? currencyCode,
  }) {
    return ReportFilter(
      periodType: periodType ?? this.periodType,
      referenceDate: referenceDate ?? this.referenceDate,
      currencyCode: currencyCode ?? this.currencyCode,
    );
  }
}

class ReportSummaryState {
  const ReportSummaryState({
    required this.periodType,
    required this.referenceDate,
    required this.periodStart,
    required this.periodEnd,
    required this.canGoForward,
    required this.currencyTotals,
    required this.selectedTotal,
    required this.chartBuckets,
    required this.topCategories,
    required this.transactions,
    required this.categoryById,
  });

  final ReportPeriodType periodType;
  final DateTime referenceDate;
  final DateTime periodStart;
  final DateTime periodEnd;
  final bool canGoForward;
  final List<CurrencyTotal> currencyTotals;
  final CurrencyTotal selectedTotal;
  final List<ReportChartBucket> chartBuckets;
  final List<ReportCategorySpend> topCategories;
  final List<TransactionEntity> transactions;
  final Map<String, CategoryEntity> categoryById;

  String get currencyCode => selectedTotal.currencyCode;
}

final reportFilterProvider =
    NotifierProvider<ReportFilterNotifier, ReportFilter>(
      ReportFilterNotifier.new,
    );

class ReportFilterNotifier extends Notifier<ReportFilter> {
  @override
  ReportFilter build() => ReportFilter(
    periodType: ReportPeriodType.month,
    referenceDate: _dateOnly(DateTime.now()),
  );

  void changePeriod(ReportPeriodType type) {
    state = state.copyWith(
      periodType: type,
      referenceDate: _dateOnly(DateTime.now()),
    );
  }

  void shiftPeriod(int direction) {
    state = state.copyWith(
      referenceDate: _shiftDate(
        state.periodType,
        state.referenceDate,
        direction,
      ),
    );
  }

  void setReferenceDate(DateTime date) {
    state = state.copyWith(referenceDate: _dateOnly(date));
  }

  void changeCurrency(String currencyCode) {
    state = state.copyWith(currencyCode: currencyCode);
  }
}

final reportsViewModelProvider =
    AsyncNotifierProvider<ReportsViewModel, ReportSummaryState>(
      ReportsViewModel.new,
    );

class ReportsViewModel extends AsyncNotifier<ReportSummaryState> {
  @override
  Future<ReportSummaryState> build() async {
    final filter = ref.watch(reportFilterProvider);
    final defaultCurrencyCode = ref.watch(currentCurrencyCodeProvider);
    final transactions = await ref.read(getTransactionsUseCaseProvider).call();
    final categories = await ref.read(getCategoriesUseCaseProvider).call();
    return _compute(filter, defaultCurrencyCode, transactions, categories);
  }

  ReportSummaryState _compute(
    ReportFilter filter,
    String defaultCurrencyCode,
    List<TransactionEntity> allTransactions,
    List<CategoryEntity> categories,
  ) {
    final start = _periodStart(filter.periodType, filter.referenceDate);
    final end = _periodEnd(filter.periodType, filter.referenceDate);
    final inPeriod = _filterToRange(allTransactions, start, end);

    final currencyTotals = _periodTotals(
      allTransactions,
      inPeriod,
      defaultCurrencyCode,
    );
    final selectedTotal =
        currencyTotals.firstWhereOrNull(
          (t) => t.currencyCode == filter.currencyCode,
        ) ??
        currencyTotals.first;
    final transactions =
        inPeriod
            .where((t) => t.currencyCode == selectedTotal.currencyCode)
            .toList()
          ..sort((a, b) => b.dateTime.compareTo(a.dateTime));
    final categoryById = {for (final c in categories) c.id: c};

    return ReportSummaryState(
      periodType: filter.periodType,
      referenceDate: filter.referenceDate,
      periodStart: start,
      periodEnd: end,
      canGoForward: end.isBefore(_dateOnly(DateTime.now())),
      currencyTotals: currencyTotals,
      selectedTotal: selectedTotal,
      chartBuckets: _buildChartBuckets(filter.periodType, start, transactions),
      topCategories: _buildTopCategories(
        transactions,
        categoryById,
        selectedTotal.expense,
      ),
      transactions: transactions,
      categoryById: categoryById,
    );
  }
}

List<CurrencyTotal> _periodTotals(
  List<TransactionEntity> allTransactions,
  List<TransactionEntity> inPeriod,
  String defaultCurrencyCode,
) {
  final totals = {
    for (final total in CurrencyTotal.fromTransactions(inPeriod))
      total.currencyCode: total,
  };
  final usedCodes = CurrencyTotal.fromTransactions(allTransactions)
      .map((t) => t.currencyCode)
      .toList();
  return [
    for (final code in usedCodes.isEmpty ? [defaultCurrencyCode] : usedCodes)
      totals[code] ?? CurrencyTotal(currencyCode: code),
  ];
}

DateTime _periodStart(ReportPeriodType type, DateTime reference) {
  return switch (type) {
    ReportPeriodType.day => _dateOnly(reference),
    ReportPeriodType.week => _addDays(reference, 1 - reference.weekday),
    ReportPeriodType.month => DateTime(reference.year, reference.month),
    ReportPeriodType.year => DateTime(reference.year),
  };
}

DateTime _periodEnd(ReportPeriodType type, DateTime reference) {
  return switch (type) {
    ReportPeriodType.day => _dateOnly(reference),
    ReportPeriodType.week => _addDays(reference, 7 - reference.weekday),
    ReportPeriodType.month => DateTime(reference.year, reference.month + 1, 0),
    ReportPeriodType.year => DateTime(reference.year, 12, 31),
  };
}

DateTime _shiftDate(ReportPeriodType type, DateTime reference, int direction) {
  return switch (type) {
    ReportPeriodType.day => _addDays(reference, direction),
    ReportPeriodType.week => _addDays(reference, 7 * direction),
    ReportPeriodType.month => DateTime(
      reference.year,
      reference.month + direction,
    ),
    ReportPeriodType.year => DateTime(reference.year + direction),
  };
}

List<TransactionEntity> _filterToRange(
  List<TransactionEntity> transactions,
  DateTime start,
  DateTime end,
) {
  final endExclusive = _addDays(end, 1);
  return transactions
      .where(
        (t) => !t.dateTime.isBefore(start) && t.dateTime.isBefore(endExclusive),
      )
      .toList();
}

List<ReportChartBucket> _buildChartBuckets(
  ReportPeriodType type,
  DateTime start,
  List<TransactionEntity> transactions,
) {
  final bucketStarts = switch (type) {
    ReportPeriodType.day => const <DateTime>[],
    ReportPeriodType.week => [for (var i = 0; i < 7; i++) _addDays(start, i)],
    ReportPeriodType.month => [
      for (var i = 0; i < DateTime(start.year, start.month + 1, 0).day; i++)
        _addDays(start, i),
    ],
    ReportPeriodType.year => [
      for (var month = 1; month <= 12; month++) DateTime(start.year, month),
    ],
  };
  final byBucket = groupBy(
    transactions,
    (t) => type == ReportPeriodType.year
        ? DateTime(t.dateTime.year, t.dateTime.month)
        : _dateOnly(t.dateTime),
  );
  return [
    for (final bucketStart in bucketStarts)
      ReportChartBucket(
        date: bucketStart,
        expense: _sumByType(byBucket[bucketStart], TransactionType.expense),
        income: _sumByType(byBucket[bucketStart], TransactionType.income),
      ),
  ];
}

List<ReportCategorySpend> _buildTopCategories(
  List<TransactionEntity> transactions,
  Map<String, CategoryEntity> categoryById,
  double totalExpense,
) {
  if (totalExpense == 0) return const [];

  final spentByCategory = <String, double>{};
  for (final t in transactions) {
    if (t.type != TransactionType.expense) continue;
    spentByCategory[t.categoryId] =
        (spentByCategory[t.categoryId] ?? 0) + t.amount;
  }

  final ranked = spentByCategory.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));
  return ranked
      .take(5)
      .map(
        (entry) => ReportCategorySpend(
          category: categoryById[entry.key],
          amount: entry.value,
          share: entry.value / totalExpense,
        ),
      )
      .toList();
}

double _sumByType(List<TransactionEntity>? transactions, TransactionType type) {
  return (transactions ?? const <TransactionEntity>[])
      .where((t) => t.type == type)
      .fold(0, (total, t) => total + t.amount);
}

DateTime _addDays(DateTime value, int days) =>
    DateTime(value.year, value.month, value.day + days);

DateTime _dateOnly(DateTime value) => _addDays(value, 0);
