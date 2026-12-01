import 'package:flutter_test/flutter_test.dart';
import 'package:stepmath/export/report_pdf.dart';

void main() {
  test('report cards keep a side margin and stay whole across pages', () {
    const pageWidth = 612.0;
    const pageHeight = 792.0;
    const marginY = 36.0;
    const gap = 14.0;
    final maxWidth = pageWidth * reportCardWidthFactor;
    final contentHeight = pageHeight - marginY * 2;
    expect(maxWidth, lessThan(pageWidth - 80));

    final first = fitReportCard(
      imageWidth: 300,
      imageHeight: 200,
      maxWidth: maxWidth,
      maxHeight: contentHeight,
    );
    final tall = fitReportCard(
      imageWidth: 300,
      imageHeight: 2000,
      maxWidth: maxWidth,
      maxHeight: contentHeight,
    );
    expect(first.width, maxWidth);
    expect(first.height, lessThan(contentHeight));
    expect(tall.height, contentHeight);
    expect(tall.width, lessThan(maxWidth));

    final pages = paginateReportCards(
      heights: [first.height, first.height, tall.height],
      contentHeight: contentHeight,
      gap: gap,
    );
    expect(pages.first, contains(0));
    expect(pages.last, [2]);
    for (final page in pages) {
      final height = page.fold<double>(0, (used, index) {
        final card = index == 2 ? tall.height : first.height;
        return used == 0 ? card : used + gap + card;
      });
      expect(height, lessThanOrEqualTo(contentHeight));
    }
  });
}
