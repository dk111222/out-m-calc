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
  });

  final String originalQuestion;
  final String studentAnswer;
  final String correctAnswer;

  /// Null when the writing could not be read.
  final bool? isCorrect;
  final String note;

  /// Where this problem sits on the straightened page, as fractions of the image.
  final GradeBox? box;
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

/// Gemini 2.5 Flash homework grading.
///
/// A compile-time `--dart-define=GEMINI_API_KEY=...` still wins. Otherwise
/// Android reads the key from `android/gemini.properties` at build time.
class GeminiGradingService {
  GeminiGradingService({String? apiKey, HttpClient? client})
    : apiKey = apiKey ?? const String.fromEnvironment('GEMINI_API_KEY'),
      _client = client ?? HttpClient();

  final String apiKey;
  final HttpClient _client;

  static const _model = 'gemini-2.5-flash';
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

  Future<String> _request(Uint8List jpeg, String key) async {
    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/$_model:generateContent',
    ).replace(queryParameters: {'key': key});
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
        'temperature': 0,
        'responseMimeType': 'application/json',
      },
    });
    late HttpClientRequest request;
    request = await _client.postUrl(uri);
    request.headers.contentType = ContentType.json;
    request.add(utf8.encode(body));
    final response = await request.close().timeout(const Duration(seconds: 45));
    final text = await response.transform(utf8.decoder).join();
    if (response.statusCode == 429 || response.statusCode >= 500) {
      throw HttpException('Gemini ${response.statusCode}');
    }
    if (response.statusCode != 200) {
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
    final piece = parts.first;
    if (piece is! Map || piece['text'] is! String) {
      throw const FormatException('Gemini grade was empty.');
    }
    return piece['text'] as String;
  }

  void close() => _client.close(force: true);
}

class GeminiGradeException implements Exception {
  const GeminiGradeException(this.message);
  final String message;
}

const _prompt = '''
You grade one photo of an elementary-school mental-math worksheet.
Read each problem and the student's handwritten answer separately.
Reply with JSON only. Do not use markdown. Do not add any other text.
Use exactly this shape:
{"items":[{"originalQuestion":"","studentAnswer":"","correctAnswer":"","isCorrect":true,"note":"","box":{"left":0,"top":0,"right":0,"bottom":0}}]}
isCorrect must be true, false, or "unknown".
Use "unknown" when the handwriting cannot be read or is heavily crossed out.
correctAnswer is the right result of originalQuestion.
Leave studentAnswer empty when no answer was written.
box is the problem and the student's answer on this photo.
left, top, right, and bottom are fractions of the image width and height, from 0 to 1.
The box must touch that one problem and its answer, and must not cover a neighboring problem.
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
  return [
    for (final item in items)
      if (item is Map)
        GradedLine(
          originalQuestion: '${item['originalQuestion'] ?? ''}'.trim(),
          studentAnswer: '${item['studentAnswer'] ?? ''}'.trim(),
          correctAnswer: '${item['correctAnswer'] ?? ''}'.trim(),
          isCorrect: _correct(item['isCorrect']),
          note: '${item['note'] ?? ''}'.trim(),
          box: _box(item['box']),
        ),
  ].where((line) => line.originalQuestion.isNotEmpty).toList();
}

bool? _correct(Object? value) {
  if (value is bool) return value;
  final text = '$value'.trim().toLowerCase();
  if (text == 'true') return true;
  if (text == 'false') return false;
  return null;
}

GradeBox? _box(Object? raw) {
  if (raw is! Map) return null;
  final left = _edge(raw['left']);
  final top = _edge(raw['top']);
  final right = _edge(raw['right']);
  final bottom = _edge(raw['bottom']);
  if (left == null || top == null || right == null || bottom == null) {
    return null;
  }
  var edges = [left, top, right, bottom];
  final peak = edges.reduce((a, b) => a > b ? a : b);
  if (peak > 1 && peak <= 100) {
    edges = [for (final edge in edges) edge / 100];
  } else if (peak > 100 && peak <= 1000) {
    edges = [for (final edge in edges) edge / 1000];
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
