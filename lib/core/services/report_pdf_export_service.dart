import 'dart:io';
import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import 'package:budget_app/core/services/pdf_text_builder.dart';
import 'package:budget_app/domain/entities/enums.dart';
import 'package:budget_app/domain/entities/transaction_entity.dart';

class ReportPdfExportStrings {
  const ReportPdfExportStrings({
    required this.reportTitle,
    required this.summarySection,
    required this.transactionsSection,
    required this.periodLabel,
    required this.generatedAtLabel,
    required this.totalExpenseLabel,
    required this.totalIncomeLabel,
    required this.netLabel,
    required this.transactionCountLabel,
    required this.dateLabel,
    required this.titleLabel,
    required this.categoryLabel,
    required this.noteLabel,
    required this.amountLabel,
    required this.typeLabel,
    required this.unknownCategoryLabel,
    required this.expenseLabel,
    required this.incomeLabel,
  });

  final String reportTitle;
  final String summarySection;
  final String transactionsSection;
  final String periodLabel;
  final String generatedAtLabel;
  final String totalExpenseLabel;
  final String totalIncomeLabel;
  final String netLabel;
  final String transactionCountLabel;
  final String dateLabel;
  final String titleLabel;
  final String categoryLabel;
  final String noteLabel;
  final String amountLabel;
  final String typeLabel;
  final String unknownCategoryLabel;
  final String expenseLabel;
  final String incomeLabel;
}

class ReportPdfExportService {
  const ReportPdfExportService();

  static const _horizontalMargin = 32.0;
  static const _cellPadding = 6.0;
  static const _columnFlex = [2.0, 3.0, 2.0, 2.0, 1.5];
  static const _primaryColor = PdfColor.fromInt(0xFF0E7C66);
  static const _expenseColor = PdfColor.fromInt(0xFFE35D4F);
  static const _incomeColor = PdfColor.fromInt(0xFF1B9E77);
  static const _panelColor = PdfColor.fromInt(0xFFF5F7F6);

  static final double _contentWidth =
      PdfPageFormat.a4.width - _horizontalMargin * 2;

  Future<Uint8List> buildReport({
    required String periodSubtitle,
    required DateTime startDate,
    required DateTime endDate,
    required String localeTag,
    required String currencyCode,
    required int currencyDecimalDigits,
    required List<TransactionEntity> transactions,
    required Map<String, String> categoryNames,
    required double totalExpense,
    required double totalIncome,
    required double net,
    required ReportPdfExportStrings strings,
  }) async {
    final filtered = transactions.where((t) {
      final date = _dateOnly(t.dateTime);
      return !date.isBefore(_dateOnly(startDate)) &&
          !date.isAfter(_dateOnly(endDate));
    }).toList()..sort((a, b) => b.dateTime.compareTo(a.dateTime));

    final dateFormat = DateFormat.yMMMd(localeTag);
    final decimalPart = currencyDecimalDigits > 0
        ? '.${'0' * currencyDecimalDigits}'
        : '';
    final amountFormat = NumberFormat('#,##0$decimalPart');

    String formatAmount(double amount) =>
        '$currencyCode ${amountFormat.format(amount)}';

    final text = PdfTextBuilder();
    final header = await _header(text, strings.reportTitle, periodSubtitle);
    final summary = await _summary(
      text,
      strings: strings,
      period: '${dateFormat.format(startDate)} - ${dateFormat.format(endDate)}',
      generatedAt: DateFormat.yMMMd(localeTag).add_jm().format(DateTime.now()),
      totalExpense: formatAmount(totalExpense),
      totalIncome: formatAmount(totalIncome),
      net: formatAmount(net),
      transactionCount: filtered.length,
    );
    final transactionsLabel = await _sectionLabel(
      text,
      strings.transactionsSection,
    );
    final transactionsTable = filtered.isEmpty
        ? _panel(await text.build('-', fontSize: 11, maxWidth: _contentWidth))
        : await _transactionsTable(
            text,
            strings: strings,
            transactions: filtered,
            categoryNames: categoryNames,
            formatAmount: formatAmount,
            dateFormat: dateFormat,
          );

    final doc = pw.Document()
      ..addPage(
        pw.MultiPage(
          maxPages: 500,
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.symmetric(
            horizontal: _horizontalMargin,
            vertical: 36,
          ),
          build: (_) => [
            header,
            pw.SizedBox(height: 24),
            summary,
            pw.SizedBox(height: 24),
            transactionsLabel,
            pw.SizedBox(height: 8),
            transactionsTable,
          ],
        ),
      );
    return doc.save();
  }

  Future<void> shareReport({
    required Uint8List bytes,
    required String title,
    required String periodSubtitle,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final fileName = _fileName(periodSubtitle, startDate, endDate);
    final dir = await getTemporaryDirectory();
    final file = File(p.join(dir.path, fileName));
    await file.create(recursive: true);
    await file.writeAsBytes(bytes, flush: true);

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'application/pdf', name: fileName)],
        subject: title,
        title: title,
      ),
    );
  }

  Future<pw.Widget> _header(
    PdfTextBuilder text,
    String reportTitle,
    String periodSubtitle,
  ) async {
    final maxWidth = _contentWidth - 48;
    return pw.Container(
      width: double.infinity,
      color: _primaryColor,
      padding: const pw.EdgeInsets.fromLTRB(24, 20, 24, 24),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          await text.build(
            'Smart Budget',
            fontSize: 9,
            maxWidth: maxWidth,
            color: PdfColors.white,
            bold: true,
            letterSpacing: 2,
          ),
          pw.SizedBox(height: 6),
          await text.build(
            reportTitle,
            fontSize: 22,
            maxWidth: maxWidth,
            color: PdfColors.white,
            bold: true,
          ),
          pw.SizedBox(height: 4),
          await text.build(
            periodSubtitle,
            fontSize: 12,
            maxWidth: maxWidth,
            color: PdfColors.white,
          ),
        ],
      ),
    );
  }

  Future<pw.Widget> _summary(
    PdfTextBuilder text, {
    required ReportPdfExportStrings strings,
    required String period,
    required String generatedAt,
    required String totalExpense,
    required String totalIncome,
    required String net,
    required int transactionCount,
  }) async {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        await _sectionLabel(text, strings.summarySection),
        pw.SizedBox(height: 8),
        _panel(
          pw.Column(
            children: [
              await _summaryRow(text, strings.periodLabel, period),
              await _summaryRow(text, strings.generatedAtLabel, generatedAt),
              pw.Divider(color: PdfColors.grey300, height: 20),
              await _summaryRow(
                text,
                strings.totalExpenseLabel,
                totalExpense,
                valueColor: _expenseColor,
              ),
              await _summaryRow(
                text,
                strings.totalIncomeLabel,
                totalIncome,
                valueColor: _incomeColor,
              ),
              await _summaryRow(text, strings.netLabel, net),
              await _summaryRow(
                text,
                strings.transactionCountLabel,
                '$transactionCount',
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<pw.Widget> _transactionsTable(
    PdfTextBuilder text, {
    required ReportPdfExportStrings strings,
    required List<TransactionEntity> transactions,
    required Map<String, String> categoryNames,
    required String Function(double) formatAmount,
    required DateFormat dateFormat,
  }) async {
    final rows = [
      pw.TableRow(
        repeat: true,
        decoration: const pw.BoxDecoration(color: _primaryColor),
        children: await _cells(
          text,
          [
            strings.dateLabel,
            strings.titleLabel,
            strings.categoryLabel,
            strings.amountLabel,
            strings.typeLabel,
          ],
          fontSize: 9,
          color: PdfColors.white,
          bold: true,
        ),
      ),
    ];
    for (final transaction in transactions) {
      final isExpense = transaction.type == TransactionType.expense;
      rows.add(
        pw.TableRow(
          decoration: pw.BoxDecoration(
            color: rows.length.isEven ? _panelColor : PdfColors.white,
          ),
          children: await _cells(
            text,
            [
              dateFormat.format(transaction.dateTime),
              transaction.title,
              categoryNames[transaction.categoryId] ??
                  strings.unknownCategoryLabel,
              formatAmount(transaction.amount),
              isExpense ? strings.expenseLabel : strings.incomeLabel,
            ],
            fontSize: 8.5,
            amountColor: isExpense ? _expenseColor : _incomeColor,
          ),
        ),
      );
    }

    return pw.Table(
      defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
      columnWidths: {
        for (var i = 0; i < _columnFlex.length; i++)
          i: pw.FlexColumnWidth(_columnFlex[i]),
      },
      border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
      children: rows,
    );
  }

  Future<List<pw.Widget>> _cells(
    PdfTextBuilder text,
    List<String> values, {
    required double fontSize,
    PdfColor color = PdfColors.black,
    PdfColor? amountColor,
    bool bold = false,
  }) async {
    const amountColumn = 3;
    final totalFlex = _columnFlex.reduce((a, b) => a + b);
    return [
      for (var i = 0; i < values.length; i++)
        pw.Padding(
          padding: const pw.EdgeInsets.all(_cellPadding),
          child: await text.build(
            values[i],
            fontSize: fontSize,
            maxWidth:
                _contentWidth * _columnFlex[i] / totalFlex - _cellPadding * 2,
            color: i == amountColumn ? amountColor ?? color : color,
            bold: bold,
          ),
        ),
    ];
  }

  pw.Widget _panel(pw.Widget child) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(16),
      decoration: pw.BoxDecoration(
        color: _panelColor,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
        border: pw.Border.all(color: PdfColors.grey300),
      ),
      child: child,
    );
  }

  Future<pw.Widget> _sectionLabel(PdfTextBuilder text, String label) {
    return text.build(
      label.toUpperCase(),
      fontSize: 9,
      maxWidth: _contentWidth,
      color: _primaryColor,
      bold: true,
      letterSpacing: 1.5,
    );
  }

  Future<pw.Widget> _summaryRow(
    PdfTextBuilder text,
    String label,
    String value, {
    PdfColor valueColor = PdfColors.black,
  }) async {
    final maxWidth = _contentWidth / 2 - 16;
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 4),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          await text.build(
            label,
            fontSize: 11,
            maxWidth: maxWidth,
            color: PdfColors.grey700,
          ),
          await text.build(
            value,
            fontSize: 11,
            maxWidth: maxWidth,
            color: valueColor,
            bold: true,
          ),
        ],
      ),
    );
  }

  String _fileName(
    String periodSubtitle,
    DateTime startDate,
    DateTime endDate,
  ) {
    final safeTitle = periodSubtitle
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final range =
        '${DateFormat('yyyyMMdd').format(startDate)}_${DateFormat('yyyyMMdd').format(endDate)}';
    return 'report_${safeTitle.isEmpty ? 'period' : safeTitle}_$range.pdf';
  }
}

DateTime _dateOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);
