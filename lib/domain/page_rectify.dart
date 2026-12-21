import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Jpeg bytes plus the page corners, in source pixels: tl, tr, br, bl.
class PageWarp {
  const PageWarp(this.bytes, this.corners);

  final Uint8List bytes;
  final List<double> corners;
}

/// Applies the camera's orientation tag so the page is stored upright.
Uint8List uprightHomeworkPhoto(Uint8List bytes) {
  final source = img.decodeImage(bytes);
  if (source == null) return bytes;
  final oriented = img.bakeOrientation(source);
  return Uint8List.fromList(img.encodeJpg(oriented, quality: 90));
}

/// Straightens a photographed page and returns a smaller jpeg.
///
/// The four corners are the document, not the photo edges. Output stays
/// within 1280px on the long side so the grading request stays small.
Uint8List warpHomeworkPage(PageWarp job) {
  final source = img.decodeImage(job.bytes);
  if (source == null || job.corners.length < 8) return job.bytes;
  final oriented = img.bakeOrientation(source);
  final tlx = job.corners[0];
  final tly = job.corners[1];
  final trx = job.corners[2];
  final tryy = job.corners[3];
  final brx = job.corners[4];
  final bry = job.corners[5];
  final blx = job.corners[6];
  final bly = job.corners[7];
  final top = _span(tlx, tly, trx, tryy);
  final bottom = _span(blx, bly, brx, bry);
  final left = _span(tlx, tly, blx, bly);
  final right = _span(trx, tryy, brx, bry);
  var width = math.max(top, bottom).round();
  var height = math.max(left, right).round();
  width = width.clamp(32, 4000);
  height = height.clamp(32, 4000);
  final longSide = math.max(width, height);
  if (longSide > 1280) {
    final scale = 1280 / longSide;
    width = math.max(32, (width * scale).round());
    height = math.max(32, (height * scale).round());
  }
  final out = img.Image(width: width, height: height);
  final maxX = oriented.width - 1;
  final maxY = oriented.height - 1;
  for (var y = 0; y < height; y++) {
    final v = height == 1 ? 0.0 : y / (height - 1);
    for (var x = 0; x < width; x++) {
      final u = width == 1 ? 0.0 : x / (width - 1);
      final px =
          (1 - u) * (1 - v) * tlx +
          u * (1 - v) * trx +
          u * v * brx +
          (1 - u) * v * blx;
      final py =
          (1 - u) * (1 - v) * tly +
          u * (1 - v) * tryy +
          u * v * bry +
          (1 - u) * v * bly;
      out.setPixel(x, y, _sample(oriented, px, py, maxX, maxY));
    }
  }
  return Uint8List.fromList(img.encodeJpg(out, quality: 60));
}

double _span(double x0, double y0, double x1, double y1) {
  final dx = x1 - x0;
  final dy = y1 - y0;
  return math.sqrt(dx * dx + dy * dy);
}

img.Color _sample(img.Image source, double x, double y, int maxX, int maxY) {
  final x0 = x.floor().clamp(0, maxX);
  final y0 = y.floor().clamp(0, maxY);
  final x1 = (x0 + 1).clamp(0, maxX);
  final y1 = (y0 + 1).clamp(0, maxY);
  final dx = (x - x0).clamp(0.0, 1.0);
  final dy = (y - y0).clamp(0.0, 1.0);
  final a = source.getPixel(x0, y0);
  final b = source.getPixel(x1, y0);
  final c = source.getPixel(x0, y1);
  final d = source.getPixel(x1, y1);
  double mix(num p, num q, num r, num s) {
    final top = p + (q - p) * dx;
    final bottom = r + (s - r) * dx;
    return top + (bottom - top) * dy;
  }

  return img.ColorRgb8(
    mix(a.r, b.r, c.r, d.r).round().clamp(0, 255),
    mix(a.g, b.g, c.g, d.g).round().clamp(0, 255),
    mix(a.b, b.b, c.b, d.b).round().clamp(0, 255),
  );
}
