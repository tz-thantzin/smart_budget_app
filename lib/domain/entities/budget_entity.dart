import 'package:budget_app/domain/entities/enums.dart';

const _unsetCategoryId = Object();

extension BudgetPeriodRange on BudgetPeriodType {
  DateTime startOn(DateTime date) => switch (this) {
    BudgetPeriodType.daily => DateTime(date.year, date.month, date.day),
    BudgetPeriodType.weekly => DateTime(
      date.year,
      date.month,
      date.day - date.weekday + 1,
    ),
    BudgetPeriodType.monthly => DateTime(date.year, date.month),
  };

  DateTime endOn(DateTime date) => switch (this) {
    BudgetPeriodType.daily => DateTime(date.year, date.month, date.day),
    BudgetPeriodType.weekly => DateTime(
      date.year,
      date.month,
      date.day - date.weekday + 7,
    ),
    BudgetPeriodType.monthly => DateTime(date.year, date.month + 1, 0),
  };
}

class BudgetEntity {
  const BudgetEntity({
    required this.id,
    required this.title,
    required this.amountLimit,
    required this.periodType,
    required this.startDate,
    required this.endDate,
    required this.spentAmount,
    required this.alertThresholdPercent,
    required this.rolloverEnabled,
    required this.currencyCode,
    this.categoryId,
  });

  final String id;
  final String title;
  final double amountLimit;
  final String? categoryId;
  final BudgetPeriodType periodType;
  final DateTime startDate;
  final DateTime endDate;
  final double spentAmount;
  final double alertThresholdPercent;
  final bool rolloverEnabled;
  final String currencyCode;

  double get usagePercent => amountLimit == 0 ? 0 : spentAmount / amountLimit;
  double get remainingAmount => amountLimit - spentAmount;
  bool get isOverLimit => spentAmount > amountLimit;
  bool get needsAlert =>
      amountLimit > 0 && usagePercent >= alertThresholdPercent;

  BudgetEntity forPeriodOn(DateTime date) => copyWith(
    startDate: periodType.startOn(date),
    endDate: periodType.endOn(date),
  );

  BudgetEntity copyWith({
    String? id,
    String? title,
    double? amountLimit,
    Object? categoryId = _unsetCategoryId,
    BudgetPeriodType? periodType,
    DateTime? startDate,
    DateTime? endDate,
    double? spentAmount,
    double? alertThresholdPercent,
    bool? rolloverEnabled,
    String? currencyCode,
  }) {
    return BudgetEntity(
      id: id ?? this.id,
      title: title ?? this.title,
      amountLimit: amountLimit ?? this.amountLimit,
      categoryId: categoryId == _unsetCategoryId
          ? this.categoryId
          : categoryId as String?,
      periodType: periodType ?? this.periodType,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      spentAmount: spentAmount ?? this.spentAmount,
      alertThresholdPercent:
          alertThresholdPercent ?? this.alertThresholdPercent,
      rolloverEnabled: rolloverEnabled ?? this.rolloverEnabled,
      currencyCode: currencyCode ?? this.currencyCode,
    );
  }
}
