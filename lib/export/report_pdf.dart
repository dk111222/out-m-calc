import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// How wide a report card is, relative to the paper.
///
/// The rest is left and right margin, so the card is smaller than the page.
const reportCardWidthFactor = 0.72;

({double width, double height}) fitReportCard({
  required double imageWidth,
  required double imageHeight,
  required double maxWidth,
  required double maxHeight,
}) {
  var width = maxWidth;
  var height = imageWidth == 0 ? 0.0 : imageHeight * (width / imageWidth);
  if (height > maxHeight && height > 0) {
    height = maxHeight;
    width = imageHeight == 0 ? 0.0 : imageWidth * (height / imageHeight);
  }
  return (width: width, height: height);
}

/// Groups cards onto pages. A card that does not fit the room left on a page
/// moves to the next page whole.
List<List<int>> paginateReportCards({
  required List<double> heights,
  required double contentHeight,
  required double gap,
}) {
  final pages = <List<int>>[];
  var page = <int>[];
  var used = 0.0;
  for (var i = 0; i < heights.length; i++) {
    final height = heights[i];
    final fits = page.isEmpty || used + gap + height <= contentHeight;
    if (!fits) {
      pages.add(page);
      page = <int>[];
      used = 0;
    }
    if (page.isNotEmpty) used += gap;
    page.add(i);
    used += height;
  }
  if (page.isNotEmpty) pages.add(page);
  return pages;
}

/// White letter pages. Each PNG is one card, kept whole, with side margins.
Future<Uint8List> reportCardsPdf(List<Uint8List> pngs) async {
  const page = PdfPageFormat.letter;
  const marginY = 36.0;
  const gap = 14.0;
  final maxWidth = page.width * reportCardWidthFactor;
  final maxHeight = page.height - marginY * 2;
  final marginX = (page.width - maxWidth) / 2;
  final blocks = <({Uint8List png, double width, double height})>[];
  for (final png in pngs) {
    final decoded = img.decodePng(png);
    if (decoded == null || decoded.width == 0 || decoded.height == 0) {
      continue;
    }
    final fitted = fitReportCard(
      imageWidth: decoded.width.toDouble(),
      imageHeight: decoded.height.toDouble(),
      maxWidth: maxWidth,
      maxHeight: maxHeight,
    );
    if (fitted.width <= 0 || fitted.height <= 0) continue;
    final sheet = img.Image(width: decoded.width, height: decoded.height);
    img.fill(sheet, color: img.ColorRgb8(255, 255, 255));
    img.compositeImage(sheet, decoded);
    blocks.add((
      png: Uint8List.fromList(img.encodePng(sheet)),
      width: fitted.width,
      height: fitted.height,
    ));
  }
  if (blocks.isEmpty) {
    throw StateError('The report image is empty.');
  }
  final plan = paginateReportCards(
    heights: [for (final block in blocks) block.height],
    contentHeight: maxHeight,
    gap: gap,
  );
  final doc = pw.Document(compress: true);
  for (final indexes in plan) {
    doc.addPage(
      pw.Page(
        pageFormat: page,
        margin: pw.EdgeInsets.zero,
        build: (context) => pw.Container(
          width: page.width,
          height: page.height,
          color: PdfColors.white,
          padding: pw.EdgeInsets.fromLTRB(marginX, marginY, marginX, marginY),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              for (var n = 0; n < indexes.length; n++) ...[
                if (n > 0) pw.SizedBox(height: gap),
                pw.Image(
                  pw.MemoryImage(blocks[indexes[n]].png),
                  width: blocks[indexes[n]].width,
                  height: blocks[indexes[n]].height,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
  return doc.save();
}
