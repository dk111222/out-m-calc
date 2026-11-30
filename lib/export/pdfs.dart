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

/// One filtered mistake, ready for the PDF. The practice day is only a sort
/// key so the sheet matches the list, and it is not part of the row.
class MistakePdfRow {
  const MistakePdfRow({
    required this.problem,
    required this.correct,
    required this.fixed,
  });

  final String problem;
  final String correct;
  final bool fixed;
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
        MistakePdfRow(
          problem: item.userAnswer.isEmpty
              ? item.question
              : '${item.question} = ${item.userAnswer}',
          correct: item.rightAnswer,
          fixed: item.isMastered,
        ),
  ];
}

/// Letter PDF of the mistakes currently on screen. No dates.
///
/// [cjk] is the Noto Sans SC subset in assets/fonts (OFL). Source Sans draws
/// the math; Noto draws Chinese names and labels.
Future<Uint8List> buildMistakePdf({
  required String title,
  required String childName,
  required String problemLabel,
  required String correctLabel,
  required String fixedLabel,
  required String openLabel,
  required String separator,
  required List<ErrorQuestion> questions,
  required ByteData regular,
  required ByteData bold,
  required ByteData cjk,
}) async {
  final base = pw.Font.ttf(regular);
  final strong = pw.Font.ttf(bold);
  final han = pw.Font.ttf(cjk);
  final fallback = [han];
  final rows = mistakePdfRows(questions);
  final doc = pw.Document();
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.letter,
      margin: const pw.EdgeInsets.fromLTRB(48, 48, 48, 48),
      theme: pw.ThemeData.withFont(
        base: base,
        bold: strong,
        fontFallback: fallback,
      ),
      build: (context) => [
        pw.Text(
          title,
          style: pw.TextStyle(
            font: strong,
            fontSize: 22,
            fontFallback: fallback,
          ),
        ),
        if (childName.isNotEmpty) ...[
          pw.SizedBox(height: 6),
          pw.Text(
            childName,
            style: pw.TextStyle(
              font: strong,
              fontSize: 16,
              fontFallback: fallback,
            ),
          ),
        ],
        pw.SizedBox(height: 16),
        for (var index = 0; index < rows.length; index++)
          pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 12),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Expanded(
                      child: pw.Text(
                        '${index + 1}. $problemLabel$separator${rows[index].problem}',
                        style: pw.TextStyle(fontFallback: fallback),
                      ),
                    ),
                    pw.SizedBox(width: 12),
                    pw.Text(
                      rows[index].fixed ? fixedLabel : openLabel,
                      style: pw.TextStyle(font: strong, fontFallback: fallback),
                    ),
                  ],
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  '$correctLabel$separator${rows[index].correct}',
                  style: pw.TextStyle(fontFallback: fallback),
                ),
              ],
            ),
          ),
      ],
    ),
  );
  return doc.save();
}

/// A practice prompt as it should appear on the sheet. Prompts that already
/// contain an equals sign stay as written.
List<String> practicePdfLines(List<String> prompts) {
  return [
    for (final prompt in prompts)
      prompt.contains('=') ? prompt.trim() : '${prompt.trim()} =',
  ];
}

/// Letter PDF of every problem in the current practice round. No dates.
Future<Uint8List> buildPracticePdf({
  required String title,
  required String childName,
  required List<String> prompts,
  required ByteData regular,
  required ByteData bold,
  required ByteData cjk,
}) async {
  final base = pw.Font.ttf(regular);
  final strong = pw.Font.ttf(bold);
  final han = pw.Font.ttf(cjk);
  final fallback = [han];
  final lines = practicePdfLines(prompts);
  final doc = pw.Document();
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.letter,
      margin: const pw.EdgeInsets.fromLTRB(48, 48, 48, 48),
      theme: pw.ThemeData.withFont(
        base: base,
        bold: strong,
        fontFallback: fallback,
      ),
      build: (context) => [
        pw.Text(
          title,
          style: pw.TextStyle(
            font: strong,
            fontSize: 22,
            fontFallback: fallback,
          ),
        ),
        if (childName.isNotEmpty) ...[
          pw.SizedBox(height: 6),
          pw.Text(
            childName,
            style: pw.TextStyle(
              font: strong,
              fontSize: 16,
              fontFallback: fallback,
            ),
          ),
        ],
        pw.SizedBox(height: 16),
        for (var index = 0; index < lines.length; index++)
          pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 10),
            child: pw.Text(
              '${index + 1}. ${lines[index]}',
              style: pw.TextStyle(fontSize: 16, fontFallback: fallback),
            ),
          ),
      ],
    ),
  );
  return doc.save();
}
