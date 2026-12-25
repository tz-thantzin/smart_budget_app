import 'package:budget_app/core/constants/app_currency.dart';
import 'package:budget_app/core/extensions/build_context_extensions.dart';
import 'package:budget_app/core/services/report_pdf_export_service.dart';
import 'package:budget_app/core/shared_widgets/app_panel.dart';
import 'package:budget_app/core/shared_widgets/app_scaffold.dart';
import 'package:budget_app/core/shared_widgets/app_state_views.dart';
import 'package:budget_app/core/theme/app_theme.dart';
import 'package:budget_app/core/utils/formatters.dart';
import 'package:budget_app/domain/entities/enums.dart';
import 'package:budget_app/presentation/viewmodels/reports_viewmodel.dart';
import 'package:budget_app/presentation/widgets/category_avatar.dart';
import 'package:budget_app/presentation/widgets/currency_note.dart';
import 'package:budget_app/presentation/widgets/transaction_tile.dart';
import 'package:budget_app/router/app_routes.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

class ReportsAnalyticsScreen extends HookConsumerWidget {
  const ReportsAnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.localization;
    final titleStyle = Theme.of(context).textTheme.titleMedium;
    final isExporting = useState(false);
    final summaryAsync = ref.watch(reportsViewModelProvider);
    final filter = ref.read(reportFilterProvider.notifier);
    final exportService = useMemoized(() => const ReportPdfExportService());
    final summary = summaryAsync.value;

    return AppScaffold(
      title: l10n.reports,
      actions: [
        if (isExporting.value)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 14.w),
            child: SizedBox.square(
              dimension: 20.w,
              child: CircularProgressIndicator(strokeWidth: 2.w),
            ),
          )
        else
          IconButton(
            onPressed: summary == null
                ? null
                : () => _export(
                    context: context,
                    summary: summary,
                    exportService: exportService,
                    isExporting: isExporting,
                  ),
            tooltip: l10n.exportPdf,
            icon: const Icon(Icons.file_download_outlined),
          ),
      ],
      child: summaryAsync.when(
        skipLoadingOnReload: true,
        loading: () => const AppLoadingView(),
        error: (_, _) => AppErrorView(
          onRetry: () => ref.invalidate(reportsViewModelProvider),
        ),
        data: (summary) => ListView(
          padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 24.h),
          children: [
            _PeriodTabs(
              value: summary.periodType,
              onChanged: filter.changePeriod,
            ),
            SizedBox(height: 8.h),
            _PeriodNavigator(
              label: _periodLabel(context, summary),
              onPrevious: () => filter.shiftPeriod(-1),
              onNext: summary.canGoForward ? () => filter.shiftPeriod(1) : null,
              onTapDate: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: summary.referenceDate,
                  firstDate: DateTime(2000),
                  lastDate: DateTime.now(),
                );
                if (picked != null) filter.setReferenceDate(picked);
              },
            ),
            SizedBox(height: 8.h),
            CurrencyWallet(
              notes: [
                for (final total in summary.currencyTotals)
                  CurrencyNote(
                    currencyCode: total.currencyCode,
                    amount: total.expense,
                    caption: l10n.totalSpent,
                    details: [
                      NoteDetail(l10n.income, total.income),
                      NoteDetail(l10n.net, total.balance),
                    ],
                    expanded: total.currencyCode == summary.currencyCode,
                    onTap: () => filter.changeCurrency(total.currencyCode),
                  ),
              ],
            ),
            if (summary.periodType != ReportPeriodType.day) ...[
              SizedBox(height: 24.h),
              Text(l10n.spendingTrend, style: titleStyle),
              SizedBox(height: 10.h),
              _SpendBarChart(
                buckets: _formatChartBuckets(
                  context,
                  summary.periodType,
                  summary.chartBuckets,
                ),
                currencyCode: summary.currencyCode,
              ),
            ],
            SizedBox(height: 24.h),
            Text(l10n.topCategories, style: titleStyle),
            SizedBox(height: 10.h),
            _TopCategoriesPanel(
              topCategories: summary.topCategories,
              currencyCode: summary.currencyCode,
            ),
            SizedBox(height: 24.h),
            Text(
              l10n.transactionsHeader(summary.transactions.length.toString()),
              style: titleStyle,
            ),
            SizedBox(height: 10.h),
            _TransactionsPanel(summary: summary),
          ],
        ),
      ),
    );
  }

  Future<void> _export({
    required BuildContext context,
    required ReportSummaryState summary,
    required ReportPdfExportService exportService,
    required ValueNotifier<bool> isExporting,
  }) async {
    final l10n = context.localization;
    final messenger = ScaffoldMessenger.of(context);
    final categoryNames = {
      for (final entry in summary.categoryById.entries)
        entry.key: entry.value.name,
    };

    isExporting.value = true;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.exportingPdf)));

    try {
      final periodSubtitle = _periodLabel(context, summary);
      final bytes = await exportService.buildReport(
        periodSubtitle: periodSubtitle,
        startDate: summary.periodStart,
        endDate: summary.periodEnd,
        localeTag: Localizations.localeOf(context).toLanguageTag(),
        currencyCode: summary.currencyCode,
        currencyDecimalDigits: AppCurrency.fromCode(summary.currencyCode)
            .decimalDigits,
        transactions: summary.transactions,
        categoryNames: categoryNames,
        totalExpense: summary.selectedTotal.expense,
        totalIncome: summary.selectedTotal.income,
        net: summary.selectedTotal.balance,
        strings: ReportPdfExportStrings(
          reportTitle: l10n.expenseReport,
          summarySection: l10n.reportSummary,
          transactionsSection: l10n.reportTransactions,
          periodLabel: l10n.period,
          generatedAtLabel: l10n.generatedAt,
          totalExpenseLabel: l10n.totalSpent,
          totalIncomeLabel: l10n.income,
          netLabel: l10n.net,
          transactionCountLabel: l10n.transactionCount,
          dateLabel: l10n.date,
          titleLabel: l10n.title,
          categoryLabel: l10n.category,
          noteLabel: l10n.note,
          amountLabel: l10n.amount,
          typeLabel: l10n.type,
          unknownCategoryLabel: l10n.unknownCategory,
          expenseLabel: l10n.expense,
          incomeLabel: l10n.income,
        ),
      );
      await exportService.shareReport(
        bytes: bytes,
        title: l10n.expenseReport,
        periodSubtitle: periodSubtitle,
        startDate: summary.periodStart,
        endDate: summary.periodEnd,
      );
      if (!context.mounted) return;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.pdfExported)));
    } catch (e, st) {
      debugPrint('PDF export error: $e\n$st');
      if (!context.mounted) return;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.pdfExportFailed)));
    } finally {
      isExporting.value = false;
    }
  }
}

String _periodLabel(BuildContext context, ReportSummaryState summary) {
  final tag = Localizations.localeOf(context).toLanguageTag();
  return switch (summary.periodType) {
    ReportPeriodType.day => DateFormat.yMMMEd(tag).format(summary.periodStart),
    ReportPeriodType.week =>
      '${DateFormat.MMMd(tag).format(summary.periodStart)} - '
          '${DateFormat.yMMMd(tag).format(summary.periodEnd)}',
    ReportPeriodType.month => DateFormat.yMMMM(tag).format(summary.periodStart),
    ReportPeriodType.year => DateFormat.y(tag).format(summary.periodStart),
  };
}

List<_ChartBucket> _formatChartBuckets(
  BuildContext context,
  ReportPeriodType type,
  List<ReportChartBucket> buckets,
) {
  final tag = Localizations.localeOf(context).toLanguageTag();
  final axisFormat = switch (type) {
    ReportPeriodType.week => DateFormat.E(tag),
    ReportPeriodType.month => DateFormat.d(tag),
    _ => DateFormat.MMM(tag),
  };
  final titleFormat = type == ReportPeriodType.year
      ? DateFormat.yMMMM(tag)
      : DateFormat.yMMMd(tag);

  bool hasAxisLabel(DateTime date) =>
      type != ReportPeriodType.month || date.day == 1 || date.day % 5 == 0;

  return [
    for (final bucket in buckets)
      _ChartBucket(
        axisLabel: hasAxisLabel(bucket.date)
            ? axisFormat.format(bucket.date)
            : '',
        title: titleFormat.format(bucket.date),
        expense: bucket.expense,
        income: bucket.income,
      ),
  ];
}

class _PeriodTabs extends StatelessWidget {
  const _PeriodTabs({required this.value, required this.onChanged});

  final ReportPeriodType value;
  final ValueChanged<ReportPeriodType> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.localization;
    return SegmentedButton<ReportPeriodType>(
      segments: [
        ButtonSegment(value: ReportPeriodType.day, label: Text(l10n.day)),
        ButtonSegment(value: ReportPeriodType.week, label: Text(l10n.week)),
        ButtonSegment(value: ReportPeriodType.month, label: Text(l10n.month)),
        ButtonSegment(value: ReportPeriodType.year, label: Text(l10n.year)),
      ],
      selected: {value},
      showSelectedIcon: false,
      onSelectionChanged: (set) => onChanged(set.first),
    );
  }
}

class _PeriodNavigator extends StatelessWidget {
  const _PeriodNavigator({
    required this.label,
    required this.onPrevious,
    required this.onNext,
    required this.onTapDate,
  });

  final String label;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;
  final VoidCallback onTapDate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.localization;
    return Row(
      children: [
        IconButton(
          onPressed: onPrevious,
          tooltip: l10n.previousPeriodLabel,
          icon: const Icon(Icons.chevron_left_rounded),
        ),
        Expanded(
          child: InkWell(
            onTap: onTapDate,
            borderRadius: BorderRadius.circular(12.r),
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 10.h),
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium,
              ),
            ),
          ),
        ),
        IconButton(
          onPressed: onNext,
          tooltip: l10n.nextPeriodLabel,
          icon: const Icon(Icons.chevron_right_rounded),
        ),
      ],
    );
  }
}

class _ChartBucket {
  const _ChartBucket({
    required this.axisLabel,
    required this.title,
    required this.expense,
    required this.income,
  });

  final String axisLabel;
  final String title;
  final double expense;
  final double income;
}

class _SpendBarChart extends StatelessWidget {
  const _SpendBarChart({required this.buckets, required this.currencyCode});

  final List<_ChartBucket> buckets;
  final String currencyCode;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.localization;
    final expenseColor = theme.colorScheme.currencyAccent(
      AppCurrency.fromCode(currencyCode),
    );
    final incomeColor = theme.colorScheme.income;
    final mutedColor = theme.colorScheme.surfaceContainerHighest;
    final maxValue = buckets.fold<double>(0, (max, b) {
      final localMax = b.expense > b.income ? b.expense : b.income;
      return localMax > max ? localMax : max;
    });
    final isEmpty = maxValue == 0;

    final columns = [
      for (final bucket in buckets)
        _BucketColumn(
          bucket: bucket,
          maxValue: maxValue,
          expenseColor: expenseColor,
          incomeColor: incomeColor,
          mutedColor: mutedColor,
          currencyCode: currencyCode,
          expenseLabel: l10n.expense,
          incomeLabel: l10n.income,
        ),
    ];

    return AppPanel(
      padding: EdgeInsets.fromLTRB(12.w, 12.h, 12.w, 10.h),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            _LegendDot(color: expenseColor, label: l10n.expense),
            SizedBox(width: 12.w),
            _LegendDot(color: incomeColor, label: l10n.income),
          ],
        ),
        SizedBox(height: 10.h),
        SizedBox(
          height: 140.h,
          child: isEmpty
              ? Center(
                  child: Text(
                    l10n.noTransactionsInPeriod,
                    style: theme.textTheme.bodySmall,
                  ),
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  spacing: buckets.length > 12 ? 2.w : 8.w,
                  children: [
                    for (final column in columns) Expanded(child: column),
                  ],
                ),
        ),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10.w,
          height: 10.w,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3.r),
          ),
        ),
        SizedBox(width: 6.w),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            fontSize: 11.sp,
          ),
        ),
      ],
    );
  }
}

class _BucketColumn extends StatelessWidget {
  const _BucketColumn({
    required this.bucket,
    required this.maxValue,
    required this.expenseColor,
    required this.incomeColor,
    required this.mutedColor,
    required this.currencyCode,
    required this.expenseLabel,
    required this.incomeLabel,
  });

  final _ChartBucket bucket;
  final double maxValue;
  final Color expenseColor;
  final Color incomeColor;
  final Color mutedColor;
  final String currencyCode;
  final String expenseLabel;
  final String incomeLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final maxBarHeight = 100.h;

    return Tooltip(
      message: _tooltipMessage(),
      triggerMode: TooltipTriggerMode.tap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: maxBarHeight,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                _MiniBar(
                  value: bucket.expense,
                  maxValue: maxValue,
                  maxBarHeight: maxBarHeight,
                  color: expenseColor,
                  mutedColor: mutedColor,
                ),
                SizedBox(width: 1.w),
                _MiniBar(
                  value: bucket.income,
                  maxValue: maxValue,
                  maxBarHeight: maxBarHeight,
                  color: incomeColor,
                  mutedColor: mutedColor,
                ),
              ],
            ),
          ),
          SizedBox(height: 4.h),
          SizedBox(
            height: 18.h,
            child: OverflowBox(
              maxWidth: 40.w,
              child: Text(
                bucket.axisLabel,
                maxLines: 1,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontSize: 10.sp,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _tooltipMessage() {
    final parts = [bucket.title];
    if (bucket.expense > 0) {
      parts.add(
        '$expenseLabel ${Formatters.currency(bucket.expense, currencyCode: currencyCode)}',
      );
    }
    if (bucket.income > 0) {
      parts.add(
        '$incomeLabel ${Formatters.currency(bucket.income, currencyCode: currencyCode)}',
      );
    }
    return parts.join('\n');
  }
}

class _MiniBar extends StatelessWidget {
  const _MiniBar({
    required this.value,
    required this.maxValue,
    required this.maxBarHeight,
    required this.color,
    required this.mutedColor,
  });

  final double value;
  final double maxValue;
  final double maxBarHeight;
  final Color color;
  final Color mutedColor;

  @override
  Widget build(BuildContext context) {
    final ratio = maxValue == 0 ? 0.0 : (value / maxValue);
    final barHeight = (ratio * maxBarHeight)
        .clamp(value > 0 ? 4.h : 0, maxBarHeight)
        .toDouble();
    return Expanded(
      child: Container(
        height: barHeight,
        decoration: BoxDecoration(
          color: value > 0 ? color : mutedColor.withValues(alpha: 0.5),
          borderRadius: BorderRadius.vertical(top: Radius.circular(4.r)),
        ),
      ),
    );
  }
}

class _TopCategoriesPanel extends StatelessWidget {
  const _TopCategoriesPanel({
    required this.topCategories,
    required this.currencyCode,
  });

  final List<ReportCategorySpend> topCategories;
  final String currencyCode;

  @override
  Widget build(BuildContext context) {
    return AppPanel(
      padding: EdgeInsets.symmetric(vertical: 6.h),
      children: [
        if (topCategories.isEmpty)
          AppEmptyView(
            icon: Icons.pie_chart_outline_rounded,
            message: context.localization.noExpenseForPeriod,
          ),
        for (final spend in topCategories)
          _CategoryRow(spend: spend, currencyCode: currencyCode),
      ],
    );
  }
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({required this.spend, required this.currencyCode});

  final ReportCategorySpend spend;
  final String currencyCode;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final category = spend.category;
    final color = category == null
        ? theme.colorScheme.outline
        : theme.colorScheme.onSurfaceTint(Color(category.colorHex));
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
      child: Row(
        children: [
          CategoryAvatar(category: category),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        category?.name ?? context.localization.unknownCategory,
                        style: theme.textTheme.bodyLarge,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    SizedBox(width: 8.w),
                    Text(
                      Formatters.currency(
                        spend.amount,
                        currencyCode: currencyCode,
                      ),
                      style: theme.textTheme.labelLarge?.tabular,
                    ),
                  ],
                ),
                SizedBox(height: 6.h),
                Row(
                  children: [
                    Expanded(
                      child: LinearProgressIndicator(
                        value: spend.share,
                        minHeight: 6.h,
                        color: color,
                        backgroundColor: color.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(6.r),
                      ),
                    ),
                    SizedBox(
                      width: 48.w,
                      child: Text(
                        '${(spend.share * 100).round()}%',
                        textAlign: TextAlign.end,
                        style: theme.textTheme.bodySmall?.tabular,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TransactionsPanel extends StatelessWidget {
  const _TransactionsPanel({required this.summary});

  final ReportSummaryState summary;

  @override
  Widget build(BuildContext context) {
    return AppPanel(
      padding: EdgeInsets.zero,
      children: [
        if (summary.transactions.isEmpty)
          AppEmptyView(
            icon: Icons.receipt_long_outlined,
            message: context.localization.noTransactionsInPeriod,
          ),
        for (final transaction in summary.transactions)
          TransactionTile(
            transaction: transaction,
            category: summary.categoryById[transaction.categoryId],
            onTap: () =>
                context.push(AppRoutes.transactionDetail, extra: transaction),
          ),
      ],
    );
  }
}
