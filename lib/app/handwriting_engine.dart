import 'package:flutter/services.dart';

import '../domain/math_latex.dart';

/// Logical pixels are defined as 160 per inch. MyScript wants millimetres.
const mathMillimetresPerPixel = 25.4 / 160.0;

const handwritingChannel = MethodChannel('app.stepmath/handwriting');

Future<void>? _opening;

/// Loads the on-device math recognizer once for this process.
Future<void> warmHandwriting() {
  final pending = _opening;
  if (pending != null) return pending;
  final run = _open();
  _opening = run;
  return run;
}

class HandwritingUnavailable implements Exception {
  const HandwritingUnavailable();
}

/// The device license is activated on the first open, and that call needs a network.
class HandwritingNeedsNetwork implements Exception {
  const HandwritingNeedsNetwork();
}

Future<void> _open() async {
  try {
    await handwritingChannel.invokeMethod<void>('open');
  } on PlatformException catch (error) {
    _opening = null;
    if (error.code == 'HANDWRITING_OFFLINE') {
      throw const HandwritingNeedsNetwork();
    }
    throw const HandwritingUnavailable();
  } catch (_) {
    _opening = null;
    throw const HandwritingUnavailable();
  }
}

/// Sends the whole page of ink and reads it as a numeric draft.
Future<String?> recognizeMath(List<List<MathInkPoint>> strokes) async {
  await warmHandwriting();
  final payload = <List<Map<String, num>>>[];
  for (final stroke in strokes) {
    if (stroke.isEmpty) continue;
    final capped = _cap(stroke);
    payload.add([
      for (final point in capped)
        {'x': point.x, 'y': point.y, 't': point.t},
    ]);
  }
  if (payload.isEmpty) return null;
  final latex = await handwritingChannel.invokeMethod<String>('recognize', {
    'strokes': payload,
  });
  if (latex == null || latex.trim().isEmpty) return null;
  return readHandwritingResult(latex);
}

/// Drops the remembered open attempt so a test can install another channel.
void resetHandwritingEngine() {
  _opening = null;
}

List<MathInkPoint> _cap(List<MathInkPoint> stroke) {
  const maxPoints = 512;
  if (stroke.length <= maxPoints) return stroke;
  final last = stroke.length - 1;
  return [
    for (var i = 0; i < maxPoints; i++)
      stroke[(i * last / (maxPoints - 1)).round()],
  ];
}

class MathInkPoint {
  const MathInkPoint(this.x, this.y, this.t);

  final double x;
  final double y;
  final int t;
}
