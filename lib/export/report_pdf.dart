import 'dart:math';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// A letter-size PDF of the report image, split so a long page still prints.
Future<Uint8List> reportImagePdf(Uint8List png) async {
  final decoded = img.decodePng(png);
  if (decoded == null || decoded.width == 0 || decoded.height == 0) {
    throw StateError('The report image is empty.');
  }
  const page = PdfPageFormat.letter;
  final scale = page.width / decoded.width;
  final sliceHeight = max(1, (page.height / scale).floor());
  final doc = pw.Document();
  var top = 0;
  while (top < decoded.height) {
    final height = min(sliceHeight, decoded.height - top);
    final slice = img.copyCrop(
      decoded,
      x: 0,
      y: top,
      width: decoded.width,
      height: height,
    );
    final bytes = Uint8List.fromList(img.encodePng(slice));
    doc.addPage(
      pw.Page(
        pageFormat: page,
        margin: pw.EdgeInsets.zero,
        build: (context) => pw.Align(
          alignment: pw.Alignment.topCenter,
          child: pw.Image(pw.MemoryImage(bytes), fit: pw.BoxFit.fitWidth),
        ),
      ),
    );
    top += height;
  }
  return doc.save();
}
