import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';

import 'package:budget_app/core/constants/app_currency.dart';

class CurrencyChips extends StatelessWidget {
  const CurrencyChips({
    required this.currencies,
    required this.selectedCode,
    required this.onSelected,
    this.allLabel,
    super.key,
  });

  final List<AppCurrency> currencies;
  final String? selectedCode;
  final ValueChanged<String?> onSelected;
  final String? allLabel;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        spacing: 8.w,
        children: [
          if (allLabel != null)
            _CurrencyChip(
              label: allLabel!,
              color: colorScheme.primary,
              onColor: colorScheme.onPrimary,
              selected: selectedCode == null,
              onTap: () => onSelected(null),
            ),
          for (final currency in currencies)
            _CurrencyChip(
              label: '${currency.symbol} ${currency.code}',
              tooltip: currency.label,
              color: Color(currency.colorHex),
              onColor: Colors.white,
              selected: currency.code == selectedCode,
              onTap: () => onSelected(currency.code),
            ),
        ],
      ),
    );
  }
}

class _CurrencyChip extends StatelessWidget {
  const _CurrencyChip({
    required this.label,
    required this.color,
    required this.onColor,
    required this.selected,
    required this.onTap,
    this.tooltip,
  });

  final String label;
  final Color color;
  final Color onColor;
  final bool selected;
  final VoidCallback onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ChoiceChip(
      label: Text(label),
      tooltip: tooltip,
      selected: selected,
      showCheckmark: false,
      selectedColor: color,
      labelStyle: theme.textTheme.labelLarge?.copyWith(
        color: selected ? onColor : theme.colorScheme.onSurface,
      ),
      onSelected: (_) => onTap(),
    );
  }
}
