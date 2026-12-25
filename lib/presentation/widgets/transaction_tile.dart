import 'package:material_ui/material_ui.dart';

import 'package:budget_app/core/extensions/build_context_extensions.dart';
import 'package:budget_app/core/theme/app_theme.dart';
import 'package:budget_app/core/utils/formatters.dart';
import 'package:budget_app/domain/entities/category_entity.dart';
import 'package:budget_app/domain/entities/enums.dart';
import 'package:budget_app/domain/entities/transaction_entity.dart';
import 'package:budget_app/presentation/widgets/category_avatar.dart';

class TransactionTile extends StatelessWidget {
  const TransactionTile({
    required this.transaction,
    required this.category,
    required this.onTap,
    this.showDate = true,
    super.key,
  });

  final TransactionEntity transaction;
  final CategoryEntity? category;
  final VoidCallback onTap;
  final bool showDate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isIncome = transaction.type == TransactionType.income;
    final amount = Formatters.currency(
      transaction.amount,
      currencyCode: transaction.currencyCode,
    );
    return ListTile(
      onTap: onTap,
      leading: CategoryAvatar(
        category: category,
        fallbackIcon: isIncome
            ? Icons.south_west_rounded
            : Icons.north_east_rounded,
      ),
      title: Text(
        transaction.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        category?.name ?? context.localization.noCategory,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            '${isIncome ? '+' : '-'}$amount',
            style: theme.textTheme.labelLarge?.tabular.copyWith(
              color: isIncome ? theme.colorScheme.income : null,
            ),
          ),
          if (showDate)
            Text(
              Formatters.date(transaction.dateTime),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
        ],
      ),
    );
  }
}
