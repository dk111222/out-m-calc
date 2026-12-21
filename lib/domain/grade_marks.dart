import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import '../app/gemini_grading_service.dart';

/// Draws a check or a cross beside each graded problem on the straightened page.
Uint8List markGradedPage(MarkedPage page) {
  final decoded = img.decodeImage(page.jpeg);
  if (decoded == null) return page.jpeg;
  final image = img.bakeOrientation(decoded);
  final columns = _columnsFor(image, page.lines);
  for (var i = 0; i < page.lines.length; i++) {
    final line = page.lines[i];
    final correct = line.isCorrect;
    if (correct == null) continue;
    final place = _markAnchor(image, page.lines, i, columns);
    _drawMark(image, place.right, place.midY, correct);
  }
  return Uint8List.fromList(img.encodeJpg(image, quality: 85));
}

class MarkedPage {
  const MarkedPage(this.jpeg, this.lines);

  final Uint8List jpeg;
  final List<GradedLine> lines;
}

class _Column {
  const _Column(this.left, this.right);

  final double left;
  final double right;
}

class _Anchor {
  const _Anchor(this.right, this.midY);

  final int right;
  final int midY;
}

List<_Column> _columnsFor(img.Image image, List<GradedLine> lines) {
  final boxes = <GradeBox>[
    for (final line in lines)
      if (_lineBox(line) != null) _lineBox(line)!,
  ]..sort((a, b) => ((a.left + a.right) / 2).compareTo((b.left + b.right) / 2));
  if (boxes.length >= 2) {
    final groups = <List<GradeBox>>[];
    for (final box in boxes) {
      final mid = (box.left + box.right) / 2;
      if (groups.isEmpty) {
        groups.add([box]);
        continue;
      }
      final prev = groups.last.last;
      final prevMid = (prev.left + prev.right) / 2;
      if (mid - prevMid >= 0.16) {
        groups.add([box]);
      } else {
        groups.last.add(box);
      }
    }
    if (groups.length >= 2) {
      return [
        for (var i = 0; i < groups.length; i++)
          _Column(
            i == 0
                ? 0.02
                : (_groupRight(groups[i - 1]) + _groupLeft(groups[i])) / 2,
            i == groups.length - 1
                ? 0.98
                : (_groupRight(groups[i]) + _groupLeft(groups[i + 1])) / 2,
          ),
      ];
    }
  }
  return _columnsFromInk(image);
}

double _groupLeft(List<GradeBox> group) =>
    group.map((box) => box.left).reduce(math.min);

double _groupRight(List<GradeBox> group) =>
    group.map((box) => box.right).reduce(math.max);

List<_Column> _columnsFromInk(img.Image image) {
  final width = image.width;
  final density = List<int>.filled(width, 0);
  for (var x = 0; x < width; x++) {
    var ink = 0;
    for (var y = 0; y < image.height; y += 2) {
      if (_isInk(image.getPixel(x, y), 150)) ink++;
    }
    density[x] = ink;
  }
  final midStart = (width * 0.35).round();
  final midEnd = (width * 0.65).round();
  var valley = midStart;
  var valleyInk = density[midStart];
  var peak = 0;
  for (var x = 0; x < width; x++) {
    if (density[x] > peak) peak = density[x];
  }
  for (var x = midStart; x < midEnd; x++) {
    if (density[x] < valleyInk) {
      valleyInk = density[x];
      valley = x;
    }
  }
  if (peak >= 4 && valleyInk <= peak * 0.35) {
    final split = valley / width;
    return [_Column(0.02, split), _Column(split, 0.98)];
  }
  return const [_Column(0.02, 0.98)];
}

GradeBox? _lineBox(GradedLine line) => line.box ?? line.answerBox;

_Anchor _markAnchor(
  img.Image image,
  List<GradedLine> lines,
  int index,
  List<_Column> columns,
) {
  final line = lines[index];
  final box = _lineBox(line);
  final column = _columnOf(line, index, columns);
  var band = _rowBand(lines, index, box, columns.length);
  var inkRight = _rightmostInk(
    image,
    left: column.left,
    right: column.right,
    top: band.top,
    bottom: band.bottom,
  );
  if (inkRight == null) {
    band = (
      top: (band.top - 0.03).clamp(0.0, 1.0),
      bottom: (band.bottom + 0.05).clamp(0.0, 1.0),
    );
    inkRight = _rightmostInk(
      image,
      left: column.left,
      right: column.right,
      top: band.top,
      bottom: band.bottom,
    );
  }
  final fallback = line.answerBox?.right ?? box?.right ?? (column.left + 0.28);
  final rightFrac = inkRight ?? fallback.clamp(column.left, column.right);
  final inkMid = inkRight == null
      ? null
      : _inkMidY(image, right: inkRight, top: band.top, bottom: band.bottom);
  final mid = inkMid ?? ((band.top + band.bottom) / 2 * image.height).round();
  return _Anchor((rightFrac * image.width).round(), mid);
}

_Column _columnOf(GradedLine line, int index, List<_Column> columns) {
  if (columns.length == 1) return columns.first;
  final box = _lineBox(line);
  if (box != null) {
    final mid = (box.left + box.right) / 2;
    var best = columns.first;
    var bestDist = 2.0;
    for (final column in columns) {
      final dist = (mid - (column.left + column.right) / 2).abs();
      if (dist < bestDist) {
        bestDist = dist;
        best = column;
      }
    }
    return best;
  }
  return columns[index % columns.length];
}

({double top, double bottom}) _rowBand(
  List<GradedLine> lines,
  int index,
  GradeBox? box,
  int columnCount,
) {
  if (box != null) {
    final pad = math.max(0.012, (box.bottom - box.top) * 0.28);
    return (
      top: (box.top - pad).clamp(0.0, 1.0),
      bottom: (box.bottom + pad * 1.4).clamp(0.0, 1.0),
    );
  }
  final rows = math.max(1, (lines.length / math.max(columnCount, 1)).ceil());
  final row = columnCount <= 1 ? index : index ~/ columnCount;
  final top = (row + 0.12) / rows;
  final bottom = (row + 0.88) / rows;
  return (top: top.clamp(0.0, 1.0), bottom: bottom.clamp(0.0, 1.0));
}

double? _rightmostInk(
  img.Image image, {
  required double left,
  required double right,
  required double top,
  required double bottom,
}) {
  final x0 = (left * image.width).round().clamp(0, image.width - 1);
  final x1 = (right * image.width).round().clamp(0, image.width - 1);
  final y0 = (top * image.height).round().clamp(0, image.height - 1);
  final y1 = (bottom * image.height).round().clamp(0, image.height - 1);
  if (x1 <= x0 || y1 <= y0) return null;
  final samples = <int>[];
  for (var y = y0; y <= y1; y += 2) {
    for (var x = x0; x <= x1; x += 2) {
      samples.add(_luma(image.getPixel(x, y)));
    }
  }
  if (samples.isEmpty) return null;
  samples.sort();
  final paper =
      samples[(samples.length * 0.7).floor().clamp(0, samples.length - 1)];
  final cut = math.min(150, paper - 28);
  int? clusterRight;
  var clusterWidth = 0;
  var gap = 0;
  final gapLimit = math.max(8, image.width ~/ 40);
  for (var x = x1; x >= x0; x--) {
    var ink = 0;
    for (var y = y0; y <= y1; y++) {
      if (_isInk(image.getPixel(x, y), cut)) ink++;
    }
    if (ink >= 2) {
      clusterRight ??= x;
      clusterWidth++;
      gap = 0;
    } else if (clusterRight != null) {
      gap++;
      if (gap > gapLimit) {
        if (clusterWidth >= 2) return (clusterRight + 1) / image.width;
        clusterRight = null;
        clusterWidth = 0;
        gap = 0;
      }
    }
  }
  if (clusterRight != null && clusterWidth >= 2) {
    return (clusterRight + 1) / image.width;
  }
  return null;
}

int? _inkMidY(
  img.Image image, {
  required double right,
  required double top,
  required double bottom,
}) {
  final x1 = (right * image.width).round().clamp(0, image.width - 1).toInt();
  final x0 = math.max(0, x1 - math.max(10, image.width ~/ 28)).toInt();
  final y0 = (top * image.height).round().clamp(0, image.height - 1).toInt();
  final y1 = (bottom * image.height).round().clamp(0, image.height - 1).toInt();
  var sum = 0;
  var count = 0;
  for (var y = y0; y <= y1; y++) {
    for (var x = x0; x <= x1; x++) {
      if (!_isInk(image.getPixel(x, y), 150)) continue;
      sum += y;
      count++;
    }
  }
  if (count < 4) return null;
  return (sum / count).round();
}

int _luma(img.Pixel pixel) =>
    (0.299 * pixel.r + 0.587 * pixel.g + 0.114 * pixel.b).round();

bool _isInk(img.Pixel pixel, num cut) => _luma(pixel) < cut;

void _drawMark(img.Image image, int answerRight, int midY, bool correct) {
  final mark = math.max(18, (image.width * 0.045).round());
  final gap = math.max(4, (mark * 0.25).round());
  var left = answerRight + gap;
  if (left + mark > image.width - 2) {
    left = math.max(1, image.width - mark - 1);
  }
  left = left.clamp(1, math.max(1, image.width - mark - 1));
  final top = (midY - mark ~/ 2).clamp(1, math.max(1, image.height - mark - 1));
  final color = correct
      ? img.ColorRgb8(20, 140, 70)
      : img.ColorRgb8(200, 40, 40);
  final halo = img.ColorRgb8(255, 255, 255);
  final thickness = math.max(4, mark / 6);
  if (correct) {
    _stroke(
      image,
      left,
      top + mark * 0.55,
      left + mark * 0.38,
      top + mark * 0.86,
      halo,
      color,
      thickness,
    );
    _stroke(
      image,
      left + mark * 0.38,
      top + mark * 0.86,
      left + mark,
      top + mark * 0.12,
      halo,
      color,
      thickness,
    );
  } else {
    _stroke(image, left, top, left + mark, top + mark, halo, color, thickness);
    _stroke(image, left + mark, top, left, top + mark, halo, color, thickness);
  }
}

void _stroke(
  img.Image image,
  num x1,
  num y1,
  num x2,
  num y2,
  img.Color halo,
  img.Color color,
  num thickness,
) {
  _line(image, x1, y1, x2, y2, halo, thickness + 3);
  _line(image, x1, y1, x2, y2, color, thickness);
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
