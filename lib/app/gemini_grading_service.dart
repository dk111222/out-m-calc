import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// One line Gemini read from a homework photo.
class GradedLine {
  const GradedLine({
    required this.originalQuestion,
    required this.studentAnswer,
    required this.correctAnswer,
    required this.isCorrect,
    required this.note,
    this.box,
    this.answerBox,
  });

  final String originalQuestion;
  final String studentAnswer;
  final String correctAnswer;

  /// Null when the writing could not be read.
  final bool? isCorrect;
  final String note;

  /// Where this problem sits on the straightened page, as fractions of the image.
  final GradeBox? box;

  /// Where the student's written result sits on the straightened page.
  final GradeBox? answerBox;
}

/// Compact caption: original operators stay, then the written value.
String photoGradeCaption(GradedLine line) {
  var question = restorePhotoMathText(line.originalQuestion);
  final equals = question.indexOf('=');
  if (equals >= 0) question = question.substring(0, equals).trim();
  final value = line.studentAnswer.trim().isEmpty
      ? '—'
      : restorePhotoMathText(line.studentAnswer);
  return '$question = $value';
}

/// Keep printed multiply signs, and write fractions as numerator/denominator.
String restorePhotoMathText(String raw) {
  var text = raw.trim();
  text = text.replaceAll(r'\times', '×');
  text = text.replaceAll(r'\div', '÷');
  text = text.replaceAll(r'\cdot', '×');
  text = text.replaceAllMapped(
    RegExp(r'\\frac\s*\{(\d+)\}\s*\{(\d+)\}'),
    (match) => '${match[1]}/${match[2]}',
  );
  text = text.replaceAll('⁄', '/');
  text = text.replaceAllMapped(
    RegExp(r'(?<=[\d)/])\s*\*\s*(?=[\d(/])'),
    (_) => '×',
  );
  return text;
}

/// Problem bounds on the graded photo. Each edge is a fraction from 0 to 1.
class GradeBox {
  const GradeBox({
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
  });

  final double left;
  final double top;
  final double right;
  final double bottom;
}

/// Shown when the request cannot reach Gemini.
const photoGradeNetworkMessage =
    'Network request failed, photo grading requires internet.';

/// Gemini homework grading.
///
/// A compile-time `--dart-define=GEMINI_API_KEY=...` still wins. Otherwise
/// Android reads the key from `android/gemini.properties` at build time.
class GeminiGradingService {
  GeminiGradingService({String? apiKey, HttpClient? client})
    : apiKey = apiKey ?? const String.fromEnvironment('GEMINI_API_KEY'),
      _client = client ?? HttpClient();

  final String apiKey;
  final HttpClient _client;

  static const _model = 'gemini-3.5-flash-lite';
  static const _channel = MethodChannel('app.stepmath/gemini');

  Future<List<GradedLine>> grade(Uint8List jpeg) async {
    final key = await _resolvedKey();
    if (key.isEmpty) {
      throw const GeminiGradeException(
        'Photo grading is not set up on this device.',
      );
    }
    Object? last;
    for (var attempt = 0; attempt < 3; attempt++) {
      try {
        final text = await _request(jpeg, key);
        return parseGeminiGrade(text);
      } on GeminiGradeException {
        rethrow;
      } on SocketException catch (error) {
        last = error;
      } on TimeoutException catch (error) {
        last = error;
      } on HttpException catch (error) {
        last = error;
      } on HandshakeException catch (error) {
        last = error;
      } on FormatException catch (error) {
        last = error;
      }
      await Future<void>.delayed(Duration(milliseconds: 400 * (attempt + 1)));
    }
    if (last is FormatException) {
      throw const GeminiGradeException(
        'The grading result could not be read. Try the photo again.',
      );
    }
    throw const GeminiGradeException(photoGradeNetworkMessage);
  }

  Future<String> _resolvedKey() async {
    if (apiKey.isNotEmpty) return apiKey;
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return '';
    try {
      final value = await _channel.invokeMethod<String>('apiKey');
      return value?.trim() ?? '';
    } on MissingPluginException {
      return '';
    } on PlatformException {
      return '';
    }
  }

  Future<String> _request(
    Uint8List jpeg,
    String key, {
    bool withSchema = true,
  }) async {
    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/$_model:generateContent',
    );
    final body = jsonEncode({
      'contents': [
        {
          'parts': [
            {'text': _prompt},
            {
              'inline_data': {
                'mime_type': 'image/jpeg',
                'data': base64Encode(jpeg),
              },
            },
          ],
        },
      ],
      'generationConfig': {
        'responseMimeType': 'application/json',
        'thinkingConfig': {'thinkingLevel': 'MINIMAL'},
        if (withSchema) 'responseSchema': _gradeSchema,
      },
    });
    late HttpClientRequest request;
    request = await _client.postUrl(uri);
    request.headers.contentType = ContentType.json;
    request.headers.set('x-goog-api-key', key);
    request.add(utf8.encode(body));
    final response = await request.close().timeout(const Duration(seconds: 45));
    final text = await response.transform(utf8.decoder).join();
    if (response.statusCode == 429 || response.statusCode >= 500) {
      throw HttpException('Gemini ${response.statusCode}');
    }
    if (response.statusCode == 401 || response.statusCode == 403) {
      throw const GeminiGradeException(
        'Photo grading is not set up on this device.',
      );
    }
    if (response.statusCode == 400 && withSchema) {
      debugPrint('Gemini grade schema rejected, retrying without schema');
      return _request(jpeg, key, withSchema: false);
    }
    if (response.statusCode != 200) {
      debugPrint('Gemini grade HTTP ${response.statusCode}');
      throw const GeminiGradeException(
        'Photo grading could not finish. Try again.',
      );
    }
    final decoded = jsonDecode(text);
    if (decoded is! Map) {
      throw const FormatException('Gemini response was not JSON.');
    }
    final candidates = decoded['candidates'];
    if (candidates is! List || candidates.isEmpty) {
      throw const FormatException('Gemini returned no grade.');
    }
    final content = candidates.first;
    if (content is! Map) throw const FormatException('Gemini grade was empty.');
    final parts = (content['content'] as Map?)?['parts'];
    if (parts is! List || parts.isEmpty) {
      throw const FormatException('Gemini grade was empty.');
    }
    final answer = _gradeText(parts);
    if (answer == null) {
      throw const FormatException('Gemini grade was empty.');
    }
    return answer;
  }

  void close() => _client.close(force: true);
}

class GeminiGradeException implements Exception {
  const GeminiGradeException(this.message);
  final String message;
}

const _gradeSchema = {
  'type': 'OBJECT',
  'properties': {
    'items': {
      'type': 'ARRAY',
      'items': {
        'type': 'OBJECT',
        'properties': {
          'originalQuestion': {'type': 'STRING'},
          'studentAnswer': {'type': 'STRING'},
          'correctAnswer': {'type': 'STRING'},
          'isCorrect': {'type': 'STRING'},
          'note': {'type': 'STRING'},
          'box': {
            'type': 'OBJECT',
            'properties': {
              'left': {'type': 'NUMBER'},
              'top': {'type': 'NUMBER'},
              'right': {'type': 'NUMBER'},
              'bottom': {'type': 'NUMBER'},
            },
            'required': ['left', 'top', 'right', 'bottom'],
          },
          'answerBox': {
            'type': 'OBJECT',
            'properties': {
              'left': {'type': 'NUMBER'},
              'top': {'type': 'NUMBER'},
              'right': {'type': 'NUMBER'},
              'bottom': {'type': 'NUMBER'},
            },
            'required': ['left', 'top', 'right', 'bottom'],
          },
        },
        'required': [
          'originalQuestion',
          'studentAnswer',
          'correctAnswer',
          'isCorrect',
          'box',
          'answerBox',
        ],
      },
    },
  },
  'required': ['items'],
};

const _prompt = '''
You grade one photo of an elementary-school mental-math worksheet.
Read each problem and the student's handwritten answer separately.
Reply with JSON only. Do not use markdown. Do not add any other text.
Use exactly this shape:
{"items":[{"originalQuestion":"","studentAnswer":"","correctAnswer":"","isCorrect":true,"note":"","box":{"left":0,"top":0,"right":0,"bottom":0},"answerBox":{"left":0,"top":0,"right":0,"bottom":0}}]}
isCorrect must be "true", "false", or "unknown".
Use "unknown" when the handwriting cannot be read or is heavily crossed out.
originalQuestion must copy the printed problem exactly, including x, ×, ÷, and fractions. Never rewrite × or x as *. Never rewrite ÷ as /.
Write every fraction as numerator/denominator with a slash, such as 1/2 or 3/2. Do not use a stacked fraction, a horizontal bar, or \\frac.
studentAnswer is only the handwritten result. Write a fraction answer as numerator/denominator with a slash.
correctAnswer is the right result of originalQuestion, in the same style: × stays ×, ÷ stays ÷, and fractions use a slash.
Leave studentAnswer empty when no answer was written.
Every item must include box and answerBox.
box is the whole problem and the student's answer on this photo.
answerBox is only the handwritten result, tightly around those written digits.
left, top, right, and bottom are fractions of the image width and height, from 0 to 1.
Each box must touch that one problem and must not cover a neighboring problem.
On a two-column page, keep each box inside its own column.
If you also know Gemini box_2d, still fill box and answerBox.
''';

/// Reads the JSON Gemini was asked to return, including a fenced copy.
List<GradedLine> parseGeminiGrade(String raw) {
  var text = raw.trim();
  if (text.startsWith('```')) {
    text = text.replaceFirst(RegExp(r'^```(?:json)?'), '');
    final end = text.lastIndexOf('```');
    if (end >= 0) text = text.substring(0, end);
    text = text.trim();
  }
  final decoded = jsonDecode(text);
  final List<dynamic> items;
  if (decoded is List) {
    items = decoded;
  } else if (decoded is Map && decoded['items'] is List) {
    items = decoded['items'] as List;
  } else {
    throw const FormatException('Grade JSON did not list the problems.');
  }
  final scale = _pageScale(items);
  return [
    for (final item in items)
      if (item is Map)
        GradedLine(
          originalQuestion: restorePhotoMathText(
            '${item['originalQuestion'] ?? ''}',
          ),
          studentAnswer: restorePhotoMathText('${item['studentAnswer'] ?? ''}'),
          correctAnswer: restorePhotoMathText('${item['correctAnswer'] ?? ''}'),
          isCorrect: _correct(item['isCorrect']),
          note: '${item['note'] ?? ''}'.trim(),
          box:
              _box(item['box'], scale) ??
              _box2d(item['box_2d'], scale) ??
              _box(item['bbox'], scale),
          answerBox:
              _box(item['answerBox'], scale) ??
              _box2d(item['answerBox'], scale),
        ),
  ].where((line) => line.originalQuestion.isNotEmpty).toList();
}

double _pageScale(List<dynamic> items) {
  var maxEdge = 0.0;
  void consider(Object? raw) {
    if (raw is List) {
      for (final edge in raw) {
        final value = _edge(edge);
        if (value != null && value > maxEdge) maxEdge = value;
      }
      return;
    }
    if (raw is! Map) return;
    for (final key in [
      'left',
      'top',
      'right',
      'bottom',
      'xmin',
      'ymin',
      'xmax',
      'ymax',
      'x',
      'y',
      'width',
      'height',
    ]) {
      final value = _edge(raw[key]);
      if (value != null && value > maxEdge) maxEdge = value;
    }
  }

  for (final item in items) {
    if (item is! Map) continue;
    consider(item['box']);
    consider(item['answerBox']);
    consider(item['box_2d']);
    consider(item['bbox']);
  }
  if (maxEdge > 100) return 1000;
  if (maxEdge > 1) return 100;
  return 1;
}

bool? _correct(Object? value) {
  if (value is bool) return value;
  final text = '$value'.trim().toLowerCase();
  if (text == 'true') return true;
  if (text == 'false') return false;
  return null;
}

GradeBox? _box(Object? raw, double scale) {
  if (raw is List && raw.length >= 4) {
    return _boxFromEdges(raw[0], raw[1], raw[2], raw[3], scale);
  }
  if (raw is! Map) return null;
  if (raw['ymin'] != null &&
      raw['xmin'] != null &&
      raw['left'] == null &&
      raw['top'] == null) {
    return _boxFromEdges(
      raw['xmin'],
      raw['ymin'],
      raw['xmax'],
      raw['ymax'],
      scale,
    );
  }
  final left = raw['left'] ?? raw['xmin'] ?? raw['x'];
  final top = raw['top'] ?? raw['ymin'] ?? raw['y'];
  final right = raw['right'] ?? raw['xmax'];
  final bottom = raw['bottom'] ?? raw['ymax'];
  if (right == null && raw['width'] != null && left != null) {
    final width = _edge(raw['width']);
    final start = _edge(left);
    if (width != null && start != null) {
      return _boxFromEdges(
        start,
        top,
        start + width,
        bottom ?? raw['height'],
        scale,
      );
    }
  }
  if (bottom == null && raw['height'] != null && top != null) {
    final height = _edge(raw['height']);
    final start = _edge(top);
    final leftEdge = _edge(left);
    final rightEdge = _edge(right);
    if (height != null &&
        start != null &&
        leftEdge != null &&
        rightEdge != null) {
      return _boxFromEdges(leftEdge, start, rightEdge, start + height, scale);
    }
  }
  return _boxFromEdges(left, top, right, bottom, scale);
}

/// Gemini detection boxes are [ymin, xmin, ymax, xmax], often on a 0-1000 scale.
GradeBox? _box2d(Object? raw, double scale) {
  if (raw is! List || raw.length < 4) return null;
  return _boxFromEdges(raw[1], raw[0], raw[3], raw[2], scale);
}

GradeBox? _boxFromEdges(
  Object? left,
  Object? top,
  Object? right,
  Object? bottom,
  double scale,
) {
  final parsedLeft = _edge(left);
  final parsedTop = _edge(top);
  final parsedRight = _edge(right);
  final parsedBottom = _edge(bottom);
  if (parsedLeft == null ||
      parsedTop == null ||
      parsedRight == null ||
      parsedBottom == null) {
    return null;
  }
  var edges = [parsedLeft, parsedTop, parsedRight, parsedBottom];
  if (scale > 1) {
    edges = [for (final edge in edges) edge > 1 ? edge / scale : edge];
  }
  final box = GradeBox(
    left: edges[0].clamp(0.0, 1.0),
    top: edges[1].clamp(0.0, 1.0),
    right: edges[2].clamp(0.0, 1.0),
    bottom: edges[3].clamp(0.0, 1.0),
  );
  if (box.right - box.left < 0.01 || box.bottom - box.top < 0.01) return null;
  return box;
}

double? _edge(Object? value) {
  if (value is num) return value.toDouble();
  return double.tryParse('$value');
}

/// Thinking models can put a thought part before the JSON answer.
String? _gradeText(List<dynamic> parts) {
  final texts = <String>[];
  for (final piece in parts) {
    if (piece is! Map) continue;
    if (piece['thought'] == true) continue;
    final text = piece['text'];
    if (text is String && text.trim().isNotEmpty) texts.add(text);
  }
  if (texts.isEmpty) return null;
  return texts.join();
}
