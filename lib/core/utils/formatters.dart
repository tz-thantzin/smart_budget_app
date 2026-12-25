import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import 'package:budget_app/core/constants/app_constants.dart';
import 'package:budget_app/core/constants/app_currency.dart';

class Formatters {
  static const _nonBreakingSpace = '\u00A0';
  static const _localDigitZeros = [0x1040, 0x0E50];
  static final _endsWithLetter = RegExp(r'[A-Za-z]$');

  static String currency(
    double amount, {
    String currencyCode = AppConstants.defaultCurrency,
  }) {
    final currency = AppCurrency.fromCode(currencyCode);
    return NumberFormat.currency(
      name: currency.code,
      symbol: _endsWithLetter.hasMatch(currency.symbol)
          ? '${currency.symbol}$_nonBreakingSpace'
          : currency.symbol,
      decimalDigits: currency.decimalDigits,
    ).format(amount);
  }

  static String date(DateTime date) => DateFormat('dd MMM yyyy').format(date);

  static String editableAmount(double amount) =>
      NumberFormat('#,##0.######').format(amount);

  static double? parseAmount(String text) =>
      double.tryParse(normalizeDigits(text).replaceAll(RegExp(r'[,\s]'), ''));

  static String normalizeDigits(String text) {
    return String.fromCharCodes(
      text.runes.map((rune) {
        for (final zero in _localDigitZeros) {
          if (rune >= zero && rune <= zero + 9) return rune - zero + 0x30;
        }
        return rune;
      }),
    );
  }
}

class AmountInputFormatter extends TextInputFormatter {
  static final _groupBoundary = RegExp(r'\B(?=(\d{3})+$)');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final plain = Formatters.normalizeDigits(newValue.text).replaceAll(',', '');
    if (!RegExp(r'^\d*\.?\d*$').hasMatch(plain)) return oldValue;

    final parts = plain.split('.');
    parts[0] = parts[0].replaceAll(_groupBoundary, ',');
    final text = parts.join('.');

    final cursor = newValue.selection.end < 0
        ? newValue.text.length
        : newValue.selection.end;
    var remaining = newValue.text.substring(cursor).replaceAll(',', '').length;
    var offset = text.length;
    while (remaining > 0 && offset > 0) {
      offset--;
      if (text[offset] != ',') remaining--;
    }
    if (offset > 0 && text[offset - 1] == ',') offset--;
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: offset),
    );
  }
}
