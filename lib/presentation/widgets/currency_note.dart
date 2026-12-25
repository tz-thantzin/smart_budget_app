import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';

import 'package:budget_app/core/constants/app_currency.dart';
import 'package:budget_app/core/theme/app_theme.dart';
import 'package:budget_app/core/utils/formatters.dart';

class CurrencyWallet extends StatelessWidget {
  const CurrencyWallet({required this.notes, super.key});

  final List<CurrencyNote> notes;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(22.r),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 3.h,
        children: notes,
      ),
    );
  }
}

class NoteDetail {
  const NoteDetail(this.label, this.amount);

  final String label;
  final double amount;
}

class CurrencyNote extends StatelessWidget {
  const CurrencyNote({
    required this.currencyCode,
    required this.amount,
    required this.caption,
    this.details = const [],
    this.expanded = true,
    this.onTap,
    super.key,
  });

  final String currencyCode;
  final double amount;
  final String caption;
  final List<NoteDetail> details;
  final bool expanded;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final currency = AppCurrency.fromCode(currencyCode);
    return Material(
      color: Color(currency.colorHex),
      child: InkWell(
        onTap: onTap,
        child: Stack(
          children: [
            if (expanded)
              Positioned(
                right: 20.w,
                top: 14.h,
                child: ExcludeSemantics(
                  child: Text(
                    currency.symbol,
                    style: TextStyle(
                      fontSize: 64.sp,
                      height: 1,
                      fontWeight: FontWeight.w800,
                      color: Colors.white.withValues(alpha: 0.2),
                    ),
                  ),
                ),
              ),
            AnimatedSize(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: 20.w,
                  vertical: expanded ? 18.h : 12.h,
                ),
                child: expanded
                    ? _ExpandedNote(
                        currency: currency,
                        amount: amount,
                        caption: caption,
                        details: details,
                      )
                    : _CompactNote(currency: currency, amount: amount),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExpandedNote extends StatelessWidget {
  const _ExpandedNote({
    required this.currency,
    required this.amount,
    required this.caption,
    required this.details,
  });

  final AppCurrency currency;
  final double amount;
  final String caption;
  final List<NoteDetail> details;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final muted = Colors.white.withValues(alpha: 0.86);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          currency.label,
          style: textTheme.labelLarge?.copyWith(color: Colors.white),
        ),
        SizedBox(height: 10.h),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            Formatters.currency(amount, currencyCode: currency.code),
            style: textTheme.headlineLarge?.tabular.copyWith(
              color: Colors.white,
              height: 1.1,
            ),
          ),
        ),
        Text(caption, style: textTheme.bodyMedium?.copyWith(color: muted)),
        if (details.isNotEmpty) ...[
          SizedBox(height: 14.h),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 16.w,
            children: [
              for (final detail in details)
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        detail.label,
                        style: textTheme.bodySmall?.copyWith(color: muted),
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          Formatters.currency(
                            detail.amount,
                            currencyCode: currency.code,
                          ),
                          style: textTheme.labelLarge?.tabular.copyWith(
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _CompactNote extends StatelessWidget {
  const _CompactNote({required this.currency, required this.amount});

  final AppCurrency currency;
  final double amount;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      children: [
        Expanded(
          child: Text(
            currency.label,
            style: textTheme.labelLarge?.copyWith(color: Colors.white),
          ),
        ),
        SizedBox(width: 12.w),
        Text(
          Formatters.currency(amount, currencyCode: currency.code),
          style: textTheme.titleMedium?.tabular.copyWith(color: Colors.white),
        ),
      ],
    );
  }
}
