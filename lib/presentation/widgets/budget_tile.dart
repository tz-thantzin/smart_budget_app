import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';

import 'package:budget_app/core/constants/app_currency.dart';
import 'package:budget_app/core/extensions/build_context_extensions.dart';
import 'package:budget_app/core/theme/app_theme.dart';
import 'package:budget_app/core/utils/formatters.dart';
import 'package:budget_app/domain/entities/budget_entity.dart';
import 'package:budget_app/domain/entities/enums.dart';
import 'package:budget_app/l10n/app_localizations.dart';

class BudgetTile extends StatelessWidget {
  const BudgetTile({
    required this.budget,
    required this.onTap,
    this.subtitle,
    super.key,
  });

  final BudgetEntity budget;
  final VoidCallback onTap;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              budget.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium,
            ),
            if (subtitle != null)
              Text(
                subtitle!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            SizedBox(height: 10.h),
            BudgetProgress(budget: budget),
          ],
        ),
      ),
    );
  }
}

class BudgetProgress extends StatelessWidget {
  const BudgetProgress({required this.budget, super.key});

  final BudgetEntity budget;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = context.localization;
    final color = budget.isOverLimit
        ? colorScheme.error
        : budget.needsAlert
        ? colorScheme.warning
        : colorScheme.currencyAccent(AppCurrency.fromCode(budget.currencyCode));
    final spent = Formatters.currency(
      budget.spentAmount,
      currencyCode: budget.currencyCode,
    );
    final limit = Formatters.currency(
      budget.amountLimit,
      currencyCode: budget.currencyCode,
    );
    final remaining = Formatters.currency(
      budget.remainingAmount.abs(),
      currencyCode: budget.currencyCode,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LinearProgressIndicator(
          value: budget.usagePercent.clamp(0, 1).toDouble(),
          minHeight: 8.h,
          color: color,
          backgroundColor: color.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(8.r),
        ),
        SizedBox(height: 8.h),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          spacing: 12.w,
          children: [
            Expanded(
              child: Text(
                '$spent / $limit',
                style: theme.textTheme.bodySmall?.tabular,
              ),
            ),
            Text(
              budget.isOverLimit
                  ? l10n.amountOver(remaining)
                  : l10n.amountLeft(remaining),
              style: theme.textTheme.labelLarge?.tabular.copyWith(color: color),
            ),
          ],
        ),
      ],
    );
  }
}

String budgetPeriodLabel(AppLocalizations l10n, BudgetPeriodType period) {
  return switch (period) {
    BudgetPeriodType.daily => l10n.daily,
    BudgetPeriodType.weekly => l10n.weekly,
    BudgetPeriodType.monthly => l10n.monthly,
  };
}
