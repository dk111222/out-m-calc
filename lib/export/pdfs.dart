import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../domain/catalog.dart';
import '../domain/core.dart';
import '../domain/engine.dart';
import '../domain/error_question.dart';

Future<Uint8List> buildWorksheet({
  required Trick trick,
  required List<Problem> problems,
  required ByteData regular,
  required ByteData bold,
}) async {
  if (problems.length != 20 ||
      problems.any((problem) => problem.trickId != trick.id)) {
    throw ArgumentError('A worksheet is one trick and 20 problems.');
  }
  final base = pw.Font.ttf(regular);
  final strong = pw.Font.ttf(bold);
  final doc = pw.Document();
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.letter,
      theme: pw.ThemeData.withFont(base: base, bold: strong),
      build: (context) => [
        pw.Text(trick.title, style: pw.TextStyle(font: strong, fontSize: 22)),
        pw.SizedBox(height: 8),
        pw.Text('When', style: pw.TextStyle(font: strong)),
        pw.Text(trick.appliesWhen),
        pw.SizedBox(height: 6),
        pw.Text('Skip', style: pw.TextStyle(font: strong)),
        pw.Text(trick.notWhen),
        pw.SizedBox(height: 10),
        pw.Text('How', style: pw.TextStyle(font: strong, fontSize: 16)),
        ...trick.steps.map(
          (step) => pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 4),
            child: pw.Text('${step.number}  ${step.title}  ·  ${step.body}'),
          ),
        ),
        pw.SizedBox(height: 12),
        pw.Text('Problems', style: pw.TextStyle(font: strong, fontSize: 16)),
        ...List.generate(
          problems.length,
          (index) => pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 8),
            child: pw.Text('${index + 1}. ${problems[index].prompt}'),
          ),
        ),
      ],
    ),
  );
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.letter,
      theme: pw.ThemeData.withFont(base: base, bold: strong),
      build: (context) => [
        pw.Text('Answers', style: pw.TextStyle(font: strong, fontSize: 18)),
        pw.SizedBox(height: 8),
        ...List.generate(problems.length, (index) {
          final problem = problems[index];
          final steps = problem.steps
              .map((step) => '${step.number}. ${step.answer}')
              .join('   ');
          return pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 8),
            child: pw.Text(
              '${index + 1}. ${problem.prompt} = ${problem.finalAnswer}\n$steps',
            ),
          );
        }),
      ],
    ),
  );
  return doc.save();
}

Future<Uint8List> buildCertificate({
  required String learnerName,
  required String title,
  required String dateLabel,
  required ByteData regular,
  required ByteData bold,
}) async {
  final base = pw.Font.ttf(regular);
  final strong = pw.Font.ttf(bold);
  final doc = pw.Document();
  doc.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.letter.landscape,
      theme: pw.ThemeData.withFont(base: base, bold: strong),
      build: (context) => pw.Center(
        child: pw.Container(
          padding: const pw.EdgeInsets.all(32),
          decoration: pw.BoxDecoration(border: pw.Border.all(width: 2)),
          child: pw.Column(
            mainAxisSize: pw.MainAxisSize.min,
            children: [
              pw.Text(
                'Certificate',
                style: pw.TextStyle(font: strong, fontSize: 28),
              ),
              pw.SizedBox(height: 16),
              pw.Text(
                learnerName,
                style: pw.TextStyle(font: strong, fontSize: 22),
              ),
              pw.SizedBox(height: 12),
              pw.Text(title, style: const pw.TextStyle(fontSize: 16)),
              pw.SizedBox(height: 12),
              pw.Text(dateLabel, style: const pw.TextStyle(fontSize: 12)),
            ],
          ),
        ),
      ),
    ),
  );
  return doc.save();
}

/// English or Chinese sheet. US and Canada use Letter. Everywhere else uses A4.
class WorksheetLocale {
  const WorksheetLocale({required this.languageCode, this.countryCode});

  final String languageCode;
  final String? countryCode;

  bool get zh => languageCode != 'en';

  bool get usesLetter {
    if (zh) return false;
    final country = (countryCode ?? '').toUpperCase();
    return country.isEmpty || country == 'US' || country == 'CA';
  }

  String get mistakeTitle => zh ? '错题集' : 'Mistakes to Practice';

  String dateLabel(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  String pageLabel(int page, int total) =>
      zh ? '第 $page / $total 页' : 'Page $page of $total';

  PdfPageFormat get pageFormat {
    final base = usesLetter ? PdfPageFormat.letter : PdfPageFormat.a4;
    return PdfPageFormat(
      base.width,
      base.height,
      marginTop: 18 * PdfPageFormat.mm,
      marginBottom: 16 * PdfPageFormat.mm,
      marginLeft: 16 * PdfPageFormat.mm,
      marginRight: 16 * PdfPageFormat.mm,
    );
  }
}

/// ASCII file name. It never includes a child's name.
String worksheetFileName(DateTime date) {
  final year = date.year.toString().padLeft(4, '0');
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return 'practice-sheet-$year-$month-$day.pdf';
}

/// One filtered mistake, ready for the PDF. The practice day only sorts the
/// list so the sheet matches the screen, and it is not printed.
class MistakePdfRow {
  const MistakePdfRow({required this.problem});

  final String problem;
}

List<MistakePdfRow> mistakePdfRows(List<ErrorQuestion> questions) {
  final groups = <String, List<ErrorQuestion>>{};
  for (final item in questions) {
    groups
        .putIfAbsent(formatYmd(item.practiceTime.toLocal()), () => [])
        .add(item);
  }
  final days = groups.keys.toList()..sort((a, b) => b.compareTo(a));
  return [
    for (final day in days)
      for (final item in groups[day]!)
        MistakePdfRow(problem: practicePdfLines([item.question]).single),
  ];
}

/// Blank practice sheet for the mistakes on screen.
///
/// [cjk] is the Noto Sans SC font in assets/fonts (OFL). Source Sans draws
/// the math; Noto draws Chinese titles.
Future<Uint8List> buildMistakePdf({
  required List<ErrorQuestion> questions,
  required WorksheetLocale locale,
  required DateTime issuedOn,
  required ByteData regular,
  required ByteData bold,
  required ByteData cjk,
  String? title,
}) {
  return _buildSheet(
    title: title ?? locale.mistakeTitle,
    lines: [for (final row in mistakePdfRows(questions)) row.problem],
    locale: locale,
    issuedOn: issuedOn,
    regular: regular,
    bold: bold,
    cjk: cjk,
  );
}

/// A practice prompt as it should appear on the sheet. Prompts that already
/// contain an equals sign stay as written.
List<String> practicePdfLines(List<String> prompts) {
  return [
    for (final prompt in prompts)
      prompt.contains('=') ? prompt.trim() : '${prompt.trim()} =',
  ];
}

/// Blank sheet of every problem in the current practice round.
Future<Uint8List> buildPracticePdf({
  required String title,
  required List<String> prompts,
  required WorksheetLocale locale,
  required DateTime issuedOn,
  required ByteData regular,
  required ByteData bold,
  required ByteData cjk,
}) {
  return _buildSheet(
    title: title,
    lines: practicePdfLines(prompts),
    locale: locale,
    issuedOn: issuedOn,
    regular: regular,
    bold: bold,
    cjk: cjk,
  );
}

/// Forty problems stay in two columns. More than forty use three.
int sheetColumns(int problemCount) => problemCount > 40 ? 3 : 2;

/// A full page is twenty rows: forty problems in two columns, sixty in three.
const sheetRowsPerPage = 20;

/// Space left under a full page. The column drops a whole row once the
/// running height passes the page, so an exact fill hides the last row.
const sheetRowSlack = 12.0;

/// Gap that lets [sheetRowsPerPage] rows fill [bodyHeight], short of the
/// bottom by [sheetRowSlack]. A shorter page keeps this gap, so the last
/// partial page does not stretch its few rows.
double sheetRowGap({required double bodyHeight, required double rowHeight}) {
  if (rowHeight <= 0 || sheetRowsPerPage <= 1) return 0;
  final gap =
      (bodyHeight - sheetRowSlack - sheetRowsPerPage * rowHeight) /
      (sheetRowsPerPage - 1);
  if (!gap.isFinite || gap <= 0) return 0;
  return gap;
}

/// Groups whole rows onto pages. A row moves to the next page when it does
/// not fit, or when the page already holds [maxRows].
List<List<int>> packSheetRows({
  required List<double> rowHeights,
  required double rowGap,
  double? nextRowGap,
  required double firstPageBody,
  required double nextPageBody,
  int? maxRows,
}) {
  if (rowHeights.isEmpty) return const [];
  final pages = <List<int>>[];
  var batch = <int>[];
  var used = 0.0;
  var limit = firstPageBody;
  var gap = rowGap;

  void closePage() {
    if (batch.isEmpty) return;
    pages.add(batch);
    batch = [];
    used = 0;
    limit = nextPageBody;
    gap = nextRowGap ?? rowGap;
  }

  for (var i = 0; i < rowHeights.length; i++) {
    final height = rowHeights[i];
    final needed = batch.isEmpty ? height : gap + height;
    final full = maxRows != null && batch.length >= maxRows;
    // A full page of twenty rows is sized to equal the body. A fraction of a
    // point from rounding must not push that last row onto the next page.
    if (batch.isNotEmpty && (full || used + needed > limit + 0.5)) {
      closePage();
    }
    batch.add(i);
    used += batch.length == 1 ? height : gap + height;
  }
  closePage();
  return pages;
}

Future<Uint8List> _buildSheet({
  required String title,
  required List<String> lines,
  required WorksheetLocale locale,
  required DateTime issuedOn,
  required ByteData regular,
  required ByteData bold,
  required ByteData cjk,
}) async {
  if (lines.isEmpty) return Uint8List(0);
  final base = pw.Font.ttf(regular);
  final strong = pw.Font.ttf(bold);
  final han = pw.Font.ttf(cjk);
  final fallback = [han];
  final format = locale.pageFormat;
  final gray = PdfColor.fromHex('#8A8A8A');
  final rule = PdfColor.fromHex('#DCDCDC');
  final indexStyle = pw.TextStyle(
    font: base,
    fontFallback: fallback,
    fontSize: 11,
    color: gray,
  );
  final sumStyle = pw.TextStyle(
    font: base,
    fontFallback: fallback,
    fontSize: 14,
    color: PdfColors.black,
  );
  final titleStyle = pw.TextStyle(
    font: strong,
    fontFallback: fallback,
    fontSize: 22,
    fontWeight: pw.FontWeight.bold,
    color: PdfColors.black,
  );
  final dateStyle = pw.TextStyle(
    font: base,
    fontFallback: fallback,
    fontSize: 11,
    color: gray,
  );
  final footerStyle = pw.TextStyle(
    font: base,
    fontFallback: fallback,
    fontSize: 9,
    color: gray,
  );
  final doc = pw.Document(
    compress: true,
    title: title,
    author: 'StepMath',
    creator: 'StepMath',
    producer: 'StepMath',
  );
  final theme = pw.ThemeData.withFont(
    base: base,
    bold: strong,
    fontFallback: fallback,
  );
  final measureContext = pw.Context(
    document: doc.document,
  ).inheritFromAll(<pw.Inherited>[theme]);
  final contentWidth = format.availableWidth;

  double measured(pw.Widget widget) {
    return pw.Widget.measure(
      widget,
      constraints: pw.BoxConstraints(maxWidth: contentWidth),
      context: measureContext,
    ).y;
  }

  // Title and date share the first page only. The 12pt under the title is
  // part of that block, so later pages start at the top margin.
  final heading = _sheetHeading(
    title: title,
    date: locale.dateLabel(issuedOn),
    titleStyle: titleStyle,
    dateStyle: dateStyle,
  );
  final headingHeight = measured(heading);
  final columns = sheetColumns(lines.length);
  final rows = <pw.Widget>[];
  final rowHeights = <double>[];
  for (var start = 0; start < lines.length; start += columns) {
    final end = start + columns > lines.length ? lines.length : start + columns;
    final row = _sheetRow(
      [for (var i = start; i < end; i++) (index: i + 1, line: lines[i])],
      columns,
      indexStyle,
      sumStyle,
      rule,
    );
    rows.add(row);
    rowHeights.add(measured(row));
  }
  final footerHeight = measured(
    pw.Text(locale.pageLabel(1, 1), style: footerStyle),
  );
  // Margins already keep the body off the paper edge. The page number sits
  // in the bottom margin, so it is not subtracted from the body again.
  // Twenty rows use the body except for a small slack, so the last row of
  // forty problems (two columns) or sixty (three columns) stays on the page.
  final body = format.availableHeight;
  final firstBody = body - headingHeight;
  var rowHeight = 0.0;
  for (final height in rowHeights) {
    if (height > rowHeight) rowHeight = height;
  }
  final firstGap = sheetRowGap(bodyHeight: firstBody, rowHeight: rowHeight);
  final nextGap = sheetRowGap(bodyHeight: body, rowHeight: rowHeight);
  final pages = packSheetRows(
    rowHeights: rowHeights,
    rowGap: firstGap,
    nextRowGap: nextGap,
    firstPageBody: firstBody,
    nextPageBody: body,
    maxRows: sheetRowsPerPage,
  );
  final footerDrop = footerHeight + 2;
  for (var page = 0; page < pages.length; page++) {
    final indexes = pages[page];
    final rowGap = page == 0 ? firstGap : nextGap;
    doc.addPage(
      pw.Page(
        pageTheme: pw.PageTheme(
          pageFormat: format,
          theme: theme,
          buildBackground: (context) => pw.FullPage(
            ignoreMargins: true,
            child: pw.Container(color: PdfColors.white),
          ),
          buildForeground: (context) => pw.SizedBox(
            width: contentWidth,
            height: body,
            child: pw.Align(
              alignment: pw.Alignment.bottomCenter,
              child: pw.Transform.translate(
                offset: PdfPoint(0, -footerDrop),
                child: pw.Text(
                  locale.pageLabel(page + 1, pages.length),
                  style: footerStyle,
                ),
              ),
            ),
          ),
        ),
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            if (page == 0) heading,
            for (var slot = 0; slot < indexes.length; slot++) ...[
              if (slot > 0) pw.SizedBox(height: rowGap),
              rows[indexes[slot]],
            ],
          ],
        ),
      ),
    );
  }
  return doc.save();
}

const _columnGap = 28.0;

pw.Widget _sheetHeading({
  required String title,
  required String date,
  required pw.TextStyle titleStyle,
  required pw.TextStyle dateStyle,
}) {
  return pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 12),
    child: pw.Stack(
      children: [
        pw.Center(
          child: pw.Text(
            title,
            textAlign: pw.TextAlign.center,
            style: titleStyle,
          ),
        ),
        pw.Align(
          alignment: pw.Alignment.topRight,
          child: pw.Text(date, style: dateStyle),
        ),
      ],
    ),
  );
}

/// One row of [columns] problems. The row is a single widget, so a page
/// break cannot split it.
pw.Widget _sheetRow(
  List<({int index, String line})> items,
  int columns,
  pw.TextStyle indexStyle,
  pw.TextStyle sumStyle,
  PdfColor rule,
) {
  return pw.Row(
    crossAxisAlignment: pw.CrossAxisAlignment.end,
    children: [
      for (var column = 0; column < columns; column++) ...[
        if (column > 0) pw.SizedBox(width: _columnGap),
        pw.Expanded(
          child: column < items.length
              ? _sheetProblem(items[column], indexStyle, sumStyle, rule)
              : pw.SizedBox(),
        ),
      ],
    ],
  );
}

pw.Widget _sheetProblem(
  ({int index, String line}) item,
  pw.TextStyle indexStyle,
  pw.TextStyle sumStyle,
  PdfColor rule,
) {
  final blank = !item.line.contains('?');
  final expression = blank
      ? item.line.replaceFirst(RegExp(r'\s*=\s*$'), '')
      : item.line;
  return pw.Row(
    crossAxisAlignment: pw.CrossAxisAlignment.end,
    children: [
      pw.Text('${item.index}.', style: indexStyle),
      pw.SizedBox(width: 1.5 * PdfPageFormat.mm),
      pw.Flexible(child: pw.Text(expression, style: sumStyle)),
      if (blank) ...[
        pw.Text(' = ', style: sumStyle),
        pw.Container(
          width: 56,
          height: 1,
          decoration: pw.BoxDecoration(
            border: pw.Border(bottom: pw.BorderSide(color: rule, width: 0.4)),
          ),
        ),
      ],
    ],
  );
}
