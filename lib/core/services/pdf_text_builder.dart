import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// The pdf package cannot shape Burmese or Thai, so anything outside Latin-1
/// is laid out by Flutter with the device fonts and embedded as an image.
class PdfTextBuilder {
  static const _pixelRatio = 4.0;

  final _regular = pw.Font.helvetica();
  final _bold = pw.Font.helveticaBold();
  final _images = <String, Future<pw.ImageProvider>>{};

  Future<pw.Widget> build(
    String text, {
    required double fontSize,
    required double maxWidth,
    PdfColor color = PdfColors.black,
    bool bold = false,
    double letterSpacing = 0,
  }) async {
    final content = text.replaceAll('\u202f', ' ');
    if (content.runes.every((rune) => rune <= 0xFF)) {
      return pw.Text(
        content,
        style: pw.TextStyle(
          font: bold ? _bold : _regular,
          fontSize: fontSize,
          color: color,
          letterSpacing: letterSpacing,
        ),
      );
    }

    final style = TextStyle(
      fontSize: fontSize,
      fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
      color: Color(color.toInt()),
    );
    final image = await _images.putIfAbsent(
      '$content|$fontSize|$bold|${color.toInt()}|$maxWidth',
      () => _paint(content, style, maxWidth),
    );
    return pw.Image(
      image,
      width: image.width! / _pixelRatio,
      height: image.height! / _pixelRatio,
    );
  }

  Future<pw.ImageProvider> _paint(
    String text,
    TextStyle style,
    double maxWidth,
  ) async {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: maxWidth);
    final recorder = ui.PictureRecorder();
    painter.paint(Canvas(recorder)..scale(_pixelRatio), Offset.zero);
    final picture = recorder.endRecording();
    final image = await picture.toImage(
      math.max(1, (painter.width * _pixelRatio).ceil()),
      math.max(1, (painter.height * _pixelRatio).ceil()),
    );
    final pixels = await image.toByteData(
      format: ui.ImageByteFormat.rawStraightRgba,
    );
    final provider = pw.RawImage(
      bytes: pixels!.buffer.asUint8List(),
      width: image.width,
      height: image.height,
    );
    image.dispose();
    picture.dispose();
    painter.dispose();
    return provider;
  }
}
