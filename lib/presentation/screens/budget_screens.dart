import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:budget_app/core/extensions/build_context_extensions.dart';
import 'package:budget_app/core/shared_widgets/app_panel.dart';
import 'package:budget_app/core/shared_widgets/app_scaffold.dart';
import 'package:budget_app/core/shared_widgets/app_state_views.dart';
import 'package:budget_app/core/utils/formatters.dart';
import 'package:budget_app/domain/entities/budget_entity.dart';
import 'package:budget_app/domain/entities/enums.dart';
import 'package:budget_app/presentation/viewmodels/budget_viewmodel.dart';
import 'package:budget_app/presentation/viewmodels/category_viewmodel.dart';
import 'package:budget_app/presentation/viewmodels/settings_viewmodel.dart';
import 'package:budget_app/presentation/widgets/amount_field.dart';
import 'package:budget_app/presentation/widgets/budget_tile.dart';
import 'package:budget_app/presentation/widgets/category_avatar.dart';
import 'package:budget_app/presentation/widgets/category_chips.dart';
import 'package:budget_app/router/app_routes.dart';

class BudgetListScreen extends ConsumerWidget {
  const BudgetListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.localization;
    final categories = ref.watch(categoryListProvider);
    return AppScaffold(
      title: l10n.budgets,
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        onPressed: () => context.push(AppRoutes.addEditBudget),
        icon: const Icon(Icons.add_rounded),
        label: Text(l10n.setBudget),
      ),
      child: ref
          .watch(budgetViewModelProvider)
          .when(
            data: (budgets) => budgets.isEmpty
                ? AppEmptyView(
                    icon: Icons.savings_outlined,
                    message: l10n.noBudgetsYet,
                  )
                : ListView.separated(
                    padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 96.h),
                    itemCount: budgets.length,
                    separatorBuilder: (_, _) => SizedBox(height: 10.h),
                    itemBuilder: (context, index) {
                      final budget = budgets[index];
                      final category = findCategoryById(
                        categories,
                        budget.categoryId,
                      );
                      final period = budgetPeriodLabel(l10n, budget.periodType);
                      return AppPanel(
                        padding: EdgeInsets.zero,
                        children: [
                          BudgetTile(
                            budget: budget,
                            subtitle:
                                '$period, ${category?.name ?? l10n.allCategories}',
                            onTap: () => context.push(
                              AppRoutes.budgetDetail,
                              extra: budget,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
            error: (_, _) => AppErrorView(
              onRetry: () => ref.invalidate(budgetViewModelProvider),
            ),
            loading: () => const AppLoadingView(),
          ),
    );
  }
}

class CreateEditBudgetScreen extends ConsumerStatefulWidget {
  const CreateEditBudgetScreen({super.key, this.budget});

  final BudgetEntity? budget;

  @override
  ConsumerState<CreateEditBudgetScreen> createState() =>
      _CreateEditBudgetScreenState();
}

class _CreateEditBudgetScreenState
    extends ConsumerState<CreateEditBudgetScreen> {
  late final TextEditingController _title;
  late final TextEditingController _amount;
  late BudgetPeriodType _period;
  String? _categoryId;
  String? _currencyCode;
  bool _showAmountError = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final budget = widget.budget;
    _title = TextEditingController(text: budget?.title);
    _amount = TextEditingController(
      text: budget == null
          ? null
          : Formatters.editableAmount(budget.amountLimit),
    );
    _period = budget?.periodType ?? BudgetPeriodType.monthly;
    _categoryId = budget?.categoryId;
    _currencyCode = budget?.currencyCode;
  }

  @override
  void dispose() {
    _title.dispose();
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.localization;
    final budget = widget.budget;
    return AppScaffold(
      title: budget == null ? l10n.setBudget : l10n.editBudget,
      actions: [
        if (budget != null)
          IconButton(
            tooltip: l10n.delete,
            onPressed: () => _deleteBudget(context, ref, budget.id),
            icon: const Icon(Icons.delete_outline_rounded),
          ),
      ],
      bottomAction: FilledButton(
        onPressed: _isSaving ? null : _save,
        child: Text(budget == null ? l10n.saveBudget : l10n.saveChanges),
      ),
      child: ListView(
        padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 16.h),
        children: [
          SegmentedButton<BudgetPeriodType>(
            showSelectedIcon: false,
            segments: [
              for (final period in BudgetPeriodType.values)
                ButtonSegment(
                  value: period,
                  label: Text(budgetPeriodLabel(l10n, period)),
                ),
            ],
            selected: {_period},
            onSelectionChanged: (selection) =>
                setState(() => _period = selection.first),
          ),
          SizedBox(height: 20.h),
          AmountField(
            controller: _amount,
            label: l10n.limitAmount,
            currencyCode:
                _currencyCode ?? ref.watch(currentCurrencyCodeProvider),
            errorText: _showAmountError ? l10n.enterAmount : null,
            onChanged: (_) {
              if (_showAmountError) setState(() => _showAmountError = false);
            },
            onCurrencyChanged: (code) => setState(() => _currencyCode = code),
          ),
          SizedBox(height: 20.h),
          CategoryChips(
            categories: expenseCategories(ref.watch(categoryListProvider)),
            selectedId: _categoryId,
            noneLabel: l10n.allCategories,
            onSelected: (id) => setState(() => _categoryId = id),
          ),
          SizedBox(height: 16.h),
          TextField(
            controller: _title,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: l10n.titleOptional,
              prefixIcon: const Icon(Icons.edit_note_rounded),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    final amount = Formatters.parseAmount(_amount.text);
    if (amount == null || amount <= 0) {
      setState(() => _showAmountError = true);
      return;
    }

    setState(() => _isSaving = true);
    try {
      final viewModel = ref.read(budgetViewModelProvider.notifier);
      final budget = widget.budget;
      if (budget == null) {
        await viewModel.addBudget(
          title: _resolvedTitle(),
          amountLimit: amount,
          periodType: _period,
          categoryId: _categoryId,
          currencyCode: _currencyCode,
        );
      } else {
        await viewModel.updateBudget(
          budget.copyWith(
            title: _resolvedTitle(),
            amountLimit: amount,
            categoryId: _categoryId,
            periodType: _period,
            currencyCode: _currencyCode,
          ),
        );
      }
      if (!mounted) return;
      context.pop(true);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  String _resolvedTitle() {
    final title = _title.text.trim();
    if (title.isNotEmpty) return title;
    final category = findCategoryById(
      ref.read(categoryListProvider),
      _categoryId,
    );
    return category?.name ?? context.localization.allCategories;
  }
}

class BudgetDetailScreen extends ConsumerWidget {
  const BudgetDetailScreen({required this.budget, super.key});
  final BudgetEntity budget;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.localization;
    final category = findCategoryById(
      ref.watch(categoryListProvider),
      budget.categoryId,
    );
    return AppScaffold(
      title: l10n.budgetDetail,
      actions: [
        IconButton(
          tooltip: l10n.edit,
          onPressed: () async {
            final changed = await context.push<bool>(
              AppRoutes.addEditBudget,
              extra: budget,
            );
            if (changed == true && context.mounted) context.pop(true);
          },
          icon: const Icon(Icons.edit_outlined),
        ),
        IconButton(
          tooltip: l10n.delete,
          onPressed: () => _deleteBudget(context, ref, budget.id),
          icon: const Icon(Icons.delete_outline_rounded),
        ),
      ],
      child: ListView(
        padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 24.h),
        children: [
          AppPanel(
            children: [
              Text(budget.title, style: Theme.of(context).textTheme.titleLarge),
              SizedBox(height: 14.h),
              BudgetProgress(budget: budget),
            ],
          ),
          SizedBox(height: 16.h),
          AppPanel(
            padding: EdgeInsets.symmetric(vertical: 8.h),
            children: [
              ListTile(
                leading: CategoryAvatar(category: category),
                title: Text(l10n.category),
                subtitle: Text(category?.name ?? l10n.allCategories),
              ),
              ListTile(
                leading: const CircleAvatar(
                  child: Icon(Icons.date_range_rounded),
                ),
                title: Text(l10n.period),
                subtitle: Text(
                  '${budgetPeriodLabel(l10n, budget.periodType)}\n'
                  '${Formatters.date(budget.startDate)} - '
                  '${Formatters.date(budget.endDate)}',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

Future<void> _deleteBudget(
  BuildContext context,
  WidgetRef ref,
  String id,
) async {
  final l10n = context.localization;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(l10n.deleteBudgetQuestion),
      content: Text(l10n.deleteBudgetMessage),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: Text(l10n.delete),
        ),
      ],
    ),
  );

  if (confirmed != true || !context.mounted) return;
  await ref.read(budgetViewModelProvider.notifier).deleteBudget(id);
  if (!context.mounted) return;
  context.pop(true);
}
