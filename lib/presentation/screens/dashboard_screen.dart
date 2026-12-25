import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:budget_app/core/extensions/build_context_extensions.dart';
import 'package:budget_app/core/shared_widgets/app_panel.dart';
import 'package:budget_app/core/shared_widgets/app_scaffold.dart';
import 'package:budget_app/core/shared_widgets/app_state_views.dart';
import 'package:budget_app/domain/entities/dashboard_summary_entity.dart';
import 'package:budget_app/domain/entities/enums.dart';
import 'package:budget_app/domain/entities/transaction_entity.dart';
import 'package:budget_app/presentation/viewmodels/budget_viewmodel.dart';
import 'package:budget_app/presentation/viewmodels/category_viewmodel.dart';
import 'package:budget_app/presentation/viewmodels/dashboard_viewmodel.dart';
import 'package:budget_app/presentation/viewmodels/reports_viewmodel.dart';
import 'package:budget_app/presentation/viewmodels/settings_viewmodel.dart';
import 'package:budget_app/presentation/widgets/add_transaction_button.dart';
import 'package:budget_app/presentation/widgets/budget_tile.dart';
import 'package:budget_app/presentation/widgets/currency_note.dart';
import 'package:budget_app/presentation/widgets/transaction_tile.dart';
import 'package:budget_app/router/app_routes.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.localization;
    return AppScaffold(
      title: l10n.appTitle,
      actions: [
        IconButton(
          tooltip: l10n.settings,
          onPressed: () => context.push(AppRoutes.settings),
          icon: const Icon(Icons.settings_outlined),
        ),
      ],
      floatingActionButton: const AddTransactionButton(),
      child: ref
          .watch(dashboardViewModelProvider)
          .when(
            data: (data) => ListView(
              padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 96.h),
              children: [
                _MonthWallet(summary: data),
                const _BudgetWatchlist(),
                SizedBox(height: 20.h),
                _SectionHeader(
                  title: l10n.recentTransactions,
                  onViewAll: data.recentTransactions.isEmpty
                      ? null
                      : () => context.go(AppRoutes.transactionHistory),
                ),
                SizedBox(height: 8.h),
                _RecentTransactions(transactions: data.recentTransactions),
              ],
            ),
            error: (_, _) => AppErrorView(
              onRetry: () => ref.invalidate(dashboardViewModelProvider),
            ),
            loading: () => const AppLoadingView(),
          ),
    );
  }
}

class _MonthWallet extends ConsumerWidget {
  const _MonthWallet({required this.summary});

  final DashboardSummaryEntity summary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.localization;
    final totals = summary.currencyTotals.isEmpty
        ? [CurrencyTotal(currencyCode: ref.watch(currentCurrencyCodeProvider))]
        : summary.currencyTotals;
    return CurrencyWallet(
      notes: [
        for (final total in totals)
          CurrencyNote(
            currencyCode: total.currencyCode,
            amount: summary.monthTotalFor(total.currencyCode).expense,
            caption: l10n.spentThisMonth,
            details: [
              NoteDetail(
                l10n.incomeThisMonth,
                summary.monthTotalFor(total.currencyCode).income,
              ),
              NoteDetail(l10n.totalBalance, total.balance),
            ],
            onTap: () {
              ref.read(reportFilterProvider.notifier)
                ..changePeriod(ReportPeriodType.month)
                ..changeCurrency(total.currencyCode);
              context.go(AppRoutes.reports);
            },
          ),
      ],
    );
  }
}

class _BudgetWatchlist extends ConsumerWidget {
  const _BudgetWatchlist();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final budgets = (ref.watch(budgetViewModelProvider).value ?? const [])
        .sorted((a, b) => b.usagePercent.compareTo(a.usagePercent))
        .take(2)
        .toList();
    if (budgets.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(height: 20.h),
        _SectionHeader(
          title: context.localization.budgets,
          onViewAll: () => context.go(AppRoutes.budgets),
        ),
        SizedBox(height: 8.h),
        AppPanel(
          padding: EdgeInsets.zero,
          children: [
            for (final budget in budgets)
              BudgetTile(
                budget: budget,
                onTap: () =>
                    context.push(AppRoutes.budgetDetail, extra: budget),
              ),
          ],
        ),
      ],
    );
  }
}

class _RecentTransactions extends ConsumerWidget {
  const _RecentTransactions({required this.transactions});

  final List<TransactionEntity> transactions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(categoryListProvider);
    return AppPanel(
      padding: EdgeInsets.zero,
      children: [
        if (transactions.isEmpty)
          AppEmptyView(
            icon: Icons.receipt_long_outlined,
            message: context.localization.addFirstTransaction,
          ),
        for (final transaction in transactions)
          TransactionTile(
            transaction: transaction,
            category: findCategoryById(categories, transaction.categoryId),
            onTap: () =>
                context.push(AppRoutes.transactionDetail, extra: transaction),
          ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.onViewAll});

  final String title;
  final VoidCallback? onViewAll;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(title, style: Theme.of(context).textTheme.titleMedium),
        ),
        if (onViewAll != null)
          TextButton(
            onPressed: onViewAll,
            child: Text(context.localization.viewAll),
          ),
      ],
    );
  }
}
