import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import '../app/gemini_grading_service.dart';

/// Draws a check or a cross beside each graded problem on the straightened page.
Uint8List markGradedPage(MarkedPage page) {
  final decoded = img.decodeImage(page.jpeg);
  if (decoded == null) return page.jpeg;
  final image = img.bakeOrientation(decoded);
  for (final line in page.lines) {
    final box = line.box;
    final correct = line.isCorrect;
    if (box == null || correct == null) continue;
    _drawMark(image, box, correct);
  }
  return Uint8List.fromList(img.encodeJpg(image, quality: 85));
}

class MarkedPage {
  const MarkedPage(this.jpeg, this.lines);

  final Uint8List jpeg;
  final List<GradedLine> lines;
}

void _drawMark(img.Image image, GradeBox box, bool correct) {
  final mark = math.max(18, (image.width * 0.045).round());
  final gap = math.max(4, (mark * 0.25).round());
  final boxRight = (box.right * image.width).round();
  final boxLeft = (box.left * image.width).round();
  final midY = (((box.top + box.bottom) / 2) * image.height).round();
  var left = boxRight + gap;
  if (left + mark > image.width - 2) {
    left = boxLeft - gap - mark;
  }
  left = left.clamp(1, math.max(1, image.width - mark - 1));
  final top = (midY - mark ~/ 2).clamp(1, math.max(1, image.height - mark - 1));
  final color = correct
      ? img.ColorRgb8(44, 107, 72)
      : img.ColorRgb8(165, 106, 100);
  final thickness = math.max(2, mark / 7);
  if (correct) {
    _line(
      image,
      left,
      top + mark * 0.55,
      left + mark * 0.38,
      top + mark * 0.86,
      color,
      thickness,
    );
    _line(
      image,
      left + mark * 0.38,
      top + mark * 0.86,
      left + mark,
      top + mark * 0.12,
      color,
      thickness,
    );
  } else {
    _line(image, left, top, left + mark, top + mark, color, thickness);
    _line(image, left + mark, top, left, top + mark, color, thickness);
  }
}

void _line(
  img.Image image,
  num x1,
  num y1,
  num x2,
  num y2,
  img.Color color,
  num thickness,
) {
  img.drawLine(
    image,
    x1: x1.round(),
    y1: y1.round(),
    x2: x2.round(),
    y2: y2.round(),
    color: color,
    thickness: thickness,
    antialias: true,
  );
}
