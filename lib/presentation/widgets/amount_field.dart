import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';

import 'package:budget_app/core/constants/app_currency.dart';
import 'package:budget_app/core/theme/app_theme.dart';
import 'package:budget_app/core/utils/formatters.dart';
import 'package:budget_app/presentation/viewmodels/transaction_viewmodel.dart';
import 'package:budget_app/presentation/widgets/currency_chips.dart';

class AmountField extends ConsumerWidget {
  const AmountField({
    required this.controller,
    required this.label,
    required this.currencyCode,
    required this.onCurrencyChanged,
    this.errorText,
    this.onChanged,
    this.autofocus = false,
    super.key,
  });

  final TextEditingController controller;
  final String label;
  final String currencyCode;
  final ValueChanged<String> onCurrencyChanged;
  final String? errorText;
  final ValueChanged<String>? onChanged;
  final bool autofocus;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final currency = AppCurrency.fromCode(currencyCode);
    final accent = theme.colorScheme.currencyAccent(currency);
    final amountStyle = theme.textTheme.headlineLarge?.tabular;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: controller,
          autofocus: autofocus,
          onChanged: onChanged,
          keyboardType: TextInputType.numberWithOptions(
            decimal: currency.decimalDigits > 0,
          ),
          inputFormatters: [AmountInputFormatter()],
          textInputAction: TextInputAction.next,
          style: amountStyle,
          decoration: InputDecoration(
            labelText: '$label (${currency.code})',
            floatingLabelBehavior: FloatingLabelBehavior.always,
            floatingLabelStyle: TextStyle(color: accent),
            hintText: '0',
            errorText: errorText,
            fillColor: accent.withValues(alpha: 0.08),
            prefixIcon: Padding(
              padding: EdgeInsets.only(left: 16.w, right: 10.w),
              child: Text(
                currency.symbol,
                style: amountStyle?.copyWith(color: accent),
              ),
            ),
            prefixIconConstraints: const BoxConstraints(),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: accent, width: 2),
            ),
          ),
        ),
        SizedBox(height: 10.h),
        CurrencyChips(
          currencies: ref.watch(currencyOptionsProvider),
          selectedCode: currency.code,
          onSelected: (code) => onCurrencyChanged(code!),
        ),
      ],
    );
  }
}
