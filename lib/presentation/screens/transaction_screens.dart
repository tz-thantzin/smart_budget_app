import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vibration/vibration.dart';

import 'package:budget_app/core/extensions/build_context_extensions.dart';
import 'package:budget_app/core/shared_widgets/app_panel.dart';
import 'package:budget_app/core/shared_widgets/app_scaffold.dart';
import 'package:budget_app/core/shared_widgets/app_state_views.dart';
import 'package:budget_app/core/utils/formatters.dart';
import 'package:budget_app/domain/entities/enums.dart';
import 'package:budget_app/domain/entities/transaction_entity.dart';
import 'package:budget_app/l10n/app_localizations.dart';
import 'package:budget_app/presentation/viewmodels/budget_viewmodel.dart';
import 'package:budget_app/presentation/viewmodels/category_viewmodel.dart';
import 'package:budget_app/presentation/viewmodels/settings_viewmodel.dart';
import 'package:budget_app/presentation/viewmodels/transaction_viewmodel.dart';
import 'package:budget_app/presentation/widgets/add_transaction_button.dart';
import 'package:budget_app/presentation/widgets/amount_field.dart';
import 'package:budget_app/presentation/widgets/category_chips.dart';
import 'package:budget_app/presentation/widgets/currency_chips.dart';
import 'package:budget_app/presentation/widgets/currency_note.dart';
import 'package:budget_app/presentation/widgets/transaction_tile.dart';
import 'package:budget_app/router/app_routes.dart';

class AddTransactionScreen extends StatelessWidget {
  const AddTransactionScreen({super.key});

  @override
  Widget build(BuildContext context) => const _TransactionForm();
}

class EditTransactionScreen extends StatelessWidget {
  const EditTransactionScreen({required this.transaction, super.key});
  final TransactionEntity transaction;

  @override
  Widget build(BuildContext context) =>
      _TransactionForm(transaction: transaction);
}

class _TransactionForm extends ConsumerStatefulWidget {
  const _TransactionForm({this.transaction});

  final TransactionEntity? transaction;

  @override
  ConsumerState<_TransactionForm> createState() => _TransactionFormState();
}

class _TransactionFormState extends ConsumerState<_TransactionForm> {
  late final TextEditingController _title;
  late final TextEditingController _amount;
  late final TextEditingController _note;
  late TransactionType _type;
  late DateTime _selectedDate;
  String? _categoryId;
  String? _currencyCode;
  bool _showAmountError = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final transaction = widget.transaction;
    _title = TextEditingController(text: transaction?.title);
    _amount = TextEditingController(
      text: transaction == null
          ? null
          : Formatters.editableAmount(transaction.amount),
    );
    _note = TextEditingController(text: transaction?.note);
    _type = transaction?.type ?? TransactionType.expense;
    _selectedDate = transaction?.dateTime ?? DateTime.now();
    _categoryId = transaction?.categoryId;
    _currencyCode = transaction?.currencyCode;
  }

  @override
  void dispose() {
    _title.dispose();
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.localization;
    final transaction = widget.transaction;
    return AppScaffold(
      title: transaction == null ? l10n.addTransaction : l10n.editTransaction,
      actions: [
        if (transaction != null)
          IconButton(
            tooltip: l10n.delete,
            onPressed: () async {
              final deleted = await _confirmDelete(
                context,
                ref,
                transaction.id,
              );
              if (deleted && context.mounted) context.pop(true);
            },
            icon: const Icon(Icons.delete_outline_rounded),
          ),
      ],
      bottomAction: FilledButton(
        onPressed: _isSaving ? null : _save,
        child: Text(
          transaction == null ? l10n.saveTransaction : l10n.saveChanges,
        ),
      ),
      child: ListView(
        padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 16.h),
        children: [
          SegmentedButton<TransactionType>(
            showSelectedIcon: false,
            segments: [
              for (final type in [
                TransactionType.expense,
                TransactionType.income,
              ])
                ButtonSegment(
                  value: type,
                  label: Text(_transactionTypeLabel(l10n, type)),
                ),
            ],
            selected: {_type},
            onSelectionChanged: (selection) => setState(() {
              _type = selection.first;
              _categoryId = null;
            }),
          ),
          SizedBox(height: 20.h),
          AmountField(
            controller: _amount,
            label: l10n.amount,
            currencyCode:
                _currencyCode ?? ref.watch(currentCurrencyCodeProvider),
            autofocus: transaction == null,
            errorText: _showAmountError ? l10n.enterAmount : null,
            onChanged: (_) {
              if (_showAmountError) setState(() => _showAmountError = false);
            },
            onCurrencyChanged: (code) => setState(() => _currencyCode = code),
          ),
          SizedBox(height: 20.h),
          CategoryChips(
            categories: categoriesForType(
              ref.watch(categoryListProvider),
              _type,
            ),
            selectedId: _categoryId,
            onSelected: (id) => setState(() => _categoryId = id),
          ),
          SizedBox(height: 16.h),
          TextField(
            controller: _title,
            textInputAction: TextInputAction.next,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: l10n.titleOptional,
              prefixIcon: const Icon(Icons.edit_note_rounded),
            ),
          ),
          SizedBox(height: 12.h),
          _DateField(
            label: l10n.date,
            value: _selectedDate,
            onChanged: (date) => setState(() => _selectedDate = date),
          ),
          SizedBox(height: 12.h),
          TextField(
            controller: _note,
            minLines: 1,
            maxLines: 3,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: l10n.note,
              prefixIcon: const Icon(Icons.notes_rounded),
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
      final saved = await _persist(amount);
      if (!mounted) return;
      await _showBudgetAlertIfNeeded(context, ref, saved);
      if (!mounted) return;
      context.pop(true);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<TransactionEntity> _persist(double amount) async {
    final viewModel = ref.read(transactionListViewModelProvider.notifier);
    final transaction = widget.transaction;
    final note = _note.text.trim().isEmpty ? null : _note.text.trim();

    if (transaction == null) {
      return viewModel.addTransaction(
        title: _resolvedTitle(),
        amount: amount,
        type: _type,
        categoryId: _categoryId,
        walletAccountId: 'w1',
        note: note,
        dateTime: _selectedDate,
        currencyCode: _currencyCode,
      );
    }

    final updated = transaction.copyWith(
      title: _resolvedTitle(),
      amount: amount,
      type: _type,
      categoryId: _categoryId ?? '',
      dateTime: _selectedDate,
      note: note,
      currencyCode: _currencyCode,
      updatedAt: DateTime.now(),
    );
    await viewModel.updateTransaction(updated);
    return updated;
  }

  String _resolvedTitle() {
    final title = _title.text.trim();
    if (title.isNotEmpty) return title;
    final category = findCategoryById(
      ref.read(categoryListProvider),
      _categoryId,
    );
    return category?.name ?? _transactionTypeLabel(context.localization, _type);
  }
}

class TransactionDetailScreen extends ConsumerWidget {
  const TransactionDetailScreen({required this.transaction, super.key});
  final TransactionEntity transaction;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.localization;
    final category = findCategoryById(
      ref.watch(categoryListProvider),
      transaction.categoryId,
    );
    return AppScaffold(
      title: l10n.transactionDetail,
      actions: [
        IconButton(
          tooltip: l10n.edit,
          onPressed: () async {
            final changed = await context.push<bool>(
              AppRoutes.editTransaction,
              extra: transaction,
            );
            if (changed == true && context.mounted) context.pop(true);
          },
          icon: const Icon(Icons.edit_outlined),
        ),
        IconButton(
          tooltip: l10n.delete,
          onPressed: () async {
            final deleted = await _confirmDelete(context, ref, transaction.id);
            if (deleted && context.mounted) context.pop(true);
          },
          icon: const Icon(Icons.delete_outline_rounded),
        ),
      ],
      child: ListView(
        padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 24.h),
        children: [
          CurrencyWallet(
            notes: [
              CurrencyNote(
                currencyCode: transaction.currencyCode,
                amount: transaction.amount,
                caption: _transactionTypeLabel(l10n, transaction.type),
              ),
            ],
          ),
          SizedBox(height: 16.h),
          AppPanel(
            padding: EdgeInsets.symmetric(vertical: 8.h),
            children: [
              _DetailTile(
                label: l10n.title,
                value: transaction.title,
                icon: Icons.edit_note_rounded,
              ),
              _DetailTile(
                label: l10n.category,
                value: category?.name ?? l10n.noCategory,
                icon: Icons.category_outlined,
              ),
              _DetailTile(
                label: l10n.date,
                value: Formatters.date(transaction.dateTime),
                icon: Icons.calendar_today_rounded,
              ),
              if (transaction.note case final note?)
                _DetailTile(
                  label: l10n.note,
                  value: note,
                  icon: Icons.notes_rounded,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DetailTile extends StatelessWidget {
  const _DetailTile({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      leading: Icon(icon),
      title: Text(
        label,
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
      subtitle: Text(value, style: theme.textTheme.bodyLarge),
    );
  }
}

class TransactionHistoryScreen extends ConsumerStatefulWidget {
  const TransactionHistoryScreen({super.key});

  @override
  ConsumerState<TransactionHistoryScreen> createState() =>
      _TransactionHistoryScreenState();
}

class _TransactionHistoryScreenState
    extends ConsumerState<TransactionHistoryScreen> {
  String _query = '';
  bool _onlyExpense = false;
  DateTime? _selectedDate;
  String? _currencyCode;

  @override
  Widget build(BuildContext context) {
    final l10n = context.localization;
    final usedCurrencies = ref.watch(usedCurrenciesProvider);
    return AppScaffold(
      title: l10n.transactionHistory,
      floatingActionButton: const AddTransactionButton(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 8.h),
            child: TextField(
              decoration: InputDecoration(
                hintText: l10n.searchTransaction,
                prefixIcon: const Icon(Icons.search_rounded),
              ),
              onChanged: (value) => setState(() => _query = value),
            ),
          ),
          if (usedCurrencies.length > 1)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w),
              child: CurrencyChips(
                currencies: usedCurrencies,
                selectedCode: _currencyCode,
                allLabel: l10n.allCurrencies,
                onSelected: (code) => setState(() => _currencyCode = code),
              ),
            ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.w),
            child: Wrap(
              spacing: 8.w,
              children: [
                InputChip(
                  avatar: const Icon(Icons.calendar_today_rounded),
                  label: Text(
                    _selectedDate == null
                        ? l10n.allDates
                        : Formatters.date(_selectedDate!),
                  ),
                  onPressed: () async {
                    final picked = await _pickDate(
                      context,
                      _selectedDate ?? DateTime.now(),
                    );
                    if (picked != null) setState(() => _selectedDate = picked);
                  },
                  onDeleted: _selectedDate == null
                      ? null
                      : () => setState(() => _selectedDate = null),
                ),
                FilterChip(
                  label: Text(l10n.expenseOnly),
                  selected: _onlyExpense,
                  onSelected: (value) => setState(() => _onlyExpense = value),
                ),
              ],
            ),
          ),
          Expanded(
            child: ref
                .watch(transactionListViewModelProvider)
                .when(
                  data: _buildList,
                  error: (_, _) => AppErrorView(
                    onRetry: () =>
                        ref.invalidate(transactionListViewModelProvider),
                  ),
                  loading: () => const AppLoadingView(),
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildList(List<TransactionEntity> items) {
    final l10n = context.localization;
    final categories = ref.watch(categoryListProvider);
    final filtered = filterAndSortTransactions(
      items,
      query: _query,
      onlyExpense: _onlyExpense,
      selectedDate: _selectedDate,
      currencyCode: _currencyCode,
    );
    if (filtered.isEmpty) {
      return SingleChildScrollView(
        child: AppEmptyView(
          icon: Icons.receipt_long_outlined,
          message: items.isEmpty
              ? l10n.addFirstTransaction
              : l10n.noTransactionsFound,
        ),
      );
    }
    return ListView.builder(
      padding: EdgeInsets.only(bottom: 96.h),
      itemCount: filtered.length,
      itemBuilder: (context, index) {
        final transaction = filtered[index];
        final startsDay =
            index == 0 ||
            !isSameCalendarDay(
              filtered[index - 1].dateTime,
              transaction.dateTime,
            );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (startsDay) _DayHeader(date: transaction.dateTime),
            Dismissible(
              key: ValueKey(transaction.id),
              direction: DismissDirection.endToStart,
              background: const _DeleteBackground(),
              confirmDismiss: (_) async {
                await _confirmDelete(context, ref, transaction.id);
                return false;
              },
              child: TransactionTile(
                transaction: transaction,
                category: findCategoryById(categories, transaction.categoryId),
                showDate: false,
                onTap: () => context.push(
                  AppRoutes.transactionDetail,
                  extra: transaction,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _DayHeader extends StatelessWidget {
  const _DayHeader({required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.localization;
    final now = DateTime.now();
    final label = isSameCalendarDay(date, now)
        ? l10n.today
        : isSameCalendarDay(date, DateTime(now.year, now.month, now.day - 1))
        ? l10n.yesterday
        : Formatters.date(date);
    return Padding(
      padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 4.h),
      child: Text(
        label,
        style: theme.textTheme.labelLarge?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _DeleteBackground extends StatelessWidget {
  const _DeleteBackground();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return ColoredBox(
      color: colorScheme.errorContainer,
      child: Align(
        alignment: Alignment.centerRight,
        child: Padding(
          padding: EdgeInsets.only(right: 24.w),
          child: Icon(
            Icons.delete_outline_rounded,
            color: colorScheme.onErrorContainer,
          ),
        ),
      ),
    );
  }
}

class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final DateTime value;
  final ValueChanged<DateTime> onChanged;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () async {
        final picked = await _pickDate(context, value);
        if (picked != null) onChanged(picked);
      },
      borderRadius: BorderRadius.circular(16.r),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: const Icon(Icons.calendar_today_rounded),
        ),
        child: Text(Formatters.date(value)),
      ),
    );
  }
}

Future<bool> _confirmDelete(
  BuildContext context,
  WidgetRef ref,
  String id,
) async {
  final l10n = context.localization;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(l10n.deleteTransactionQuestion),
      content: Text(l10n.deleteTransactionMessage),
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

  if (confirmed != true || !context.mounted) return false;
  await ref
      .read(transactionListViewModelProvider.notifier)
      .deleteTransaction(id);
  return true;
}

Future<void> _showBudgetAlertIfNeeded(
  BuildContext context,
  WidgetRef ref,
  TransactionEntity transaction,
) async {
  if (transaction.type != TransactionType.expense) return;

  final budgets = await ref.read(budgetViewModelProvider.future);
  final alertBudget = budgetNeedingAlert(budgets, transaction);
  if (alertBudget == null || !context.mounted) return;

  await _playBudgetAlertFeedback();
  if (!context.mounted) return;

  final l10n = context.localization;
  await showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(
        alertBudget.isOverLimit ? l10n.budgetExceeded : l10n.budgetAlert,
      ),
      content: Text(
        l10n.budgetAlertMessage(
          alertBudget.title,
          (alertBudget.usagePercent * 100).clamp(0, 999).round(),
          Formatters.currency(
            alertBudget.spentAmount,
            currencyCode: alertBudget.currencyCode,
          ),
          Formatters.currency(
            alertBudget.amountLimit,
            currencyCode: alertBudget.currencyCode,
          ),
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: Text(l10n.ok),
        ),
      ],
    ),
  );
}

Future<void> _playBudgetAlertFeedback() async {
  await SystemSound.play(SystemSoundType.alert);
  await Future<void>.delayed(const Duration(milliseconds: 120));
  await SystemSound.play(SystemSoundType.alert);

  final hasVibrator = await Vibration.hasVibrator();
  if (hasVibrator) {
    final hasAmplitudeControl = await Vibration.hasAmplitudeControl();
    if (hasAmplitudeControl) {
      await Vibration.vibrate(
        pattern: const [0, 450, 140, 450, 140, 700],
        intensities: const [0, 255, 0, 255, 0, 255],
      );
    } else {
      await Vibration.vibrate(pattern: const [0, 450, 140, 450, 140, 700]);
    }
    return;
  }

  await HapticFeedback.vibrate();
  await HapticFeedback.heavyImpact();
  await Future<void>.delayed(const Duration(milliseconds: 120));
  await HapticFeedback.heavyImpact();
  await Future<void>.delayed(const Duration(milliseconds: 120));
  await HapticFeedback.vibrate();
}

String _transactionTypeLabel(AppLocalizations l10n, TransactionType type) {
  return type == TransactionType.income ? l10n.income : l10n.expense;
}

Future<DateTime?> _pickDate(BuildContext context, DateTime initialDate) {
  return showDatePicker(
    context: context,
    initialDate: initialDate,
    firstDate: DateTime(2000),
    lastDate: DateTime(DateTime.now().year + 1, 12, 31),
  );
}
