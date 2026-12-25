import 'dart:async';
import 'dart:convert';

import 'package:budget_app/core/services/report_pdf_export_service.dart';
import 'package:budget_app/domain/entities/transaction_entity.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'fakes.dart';

const _burmeseStrings = ReportPdfExportStrings(
  reportTitle: 'အသုံးစရိတ် အစီရင်ခံစာ',
  summarySection: 'အကျဉ်းချုပ်',
  transactionsSection: 'ငွေလွှဲမှတ်တမ်းများ',
  periodLabel: 'ကာလ',
  generatedAtLabel: 'ထုတ်ယူသည့်အချိန်',
  totalExpenseLabel: 'စုစုပေါင်း သုံးငွေ',
  totalIncomeLabel: 'ဝင်ငွေ',
  netLabel: 'ပိုငွေ',
  transactionCountLabel: 'အရေအတွက်',
  dateLabel: 'ရက်စွဲ',
  titleLabel: 'ခေါင်းစဉ်',
  categoryLabel: 'အမျိုးအစား',
  noteLabel: 'မှတ်ချက်',
  amountLabel: 'ပမာဏ',
  typeLabel: 'အမျိုးအစား',
  unknownCategoryLabel: 'အခြား',
  expenseLabel: 'အသုံးစရိတ်',
  incomeLabel: 'ဝင်ငွေ',
);

void main() {
  setUpAll(initializeDateFormatting);

  Future<List<int>> build(List<TransactionEntity> transactions) {
    return const ReportPdfExportService().buildReport(
      periodSubtitle: '၂၀၂၆ ဒီဇင်ဘာ',
      startDate: DateTime(2026, 12),
      endDate: DateTime(2026, 12, 31),
      localeTag: 'my',
      currencyCode: 'MMK',
      currencyDecimalDigits: 0,
      transactions: transactions,
      categoryNames: const {'food': 'อาหาร'},
      totalExpense: 385000,
      totalIncome: 0,
      net: -385000,
      strings: _burmeseStrings,
    );
  }

  test('prints Burmese and Thai without missing letters', () async {
    final log = <String>[];
    final bytes = await runZoned(
      () => build([
        transaction(
          'a',
          300000,
          'MMK',
          title: 'အမေ့ဆီ ငွေလွှဲ',
          categoryId: 'food',
          date: DateTime(2026, 12, 5),
        ),
      ]),
      zoneSpecification: ZoneSpecification(
        print: (_, _, _, line) => log.add(line),
      ),
    );
    expect(ascii.decode(bytes.take(4).toList()), '%PDF');
    expect(log.where((line) => line.contains('Unable to find')), isEmpty);
  });

  test('long reports continue on the next page', () async {
    final bytes = await build([
      for (var i = 0; i < 200; i++)
        transaction('$i', 1000, 'MMK', date: DateTime(2026, 12, 1 + i % 28)),
    ]);
    expect(bytes, isNotEmpty);
  });
}
