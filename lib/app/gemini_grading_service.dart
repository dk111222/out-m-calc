import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

/// One line Gemini read from a homework photo.
class GradedLine {
  const GradedLine({
    required this.originalQuestion,
    required this.studentAnswer,
    required this.correctAnswer,
    required this.isCorrect,
    required this.note,
  });

  final String originalQuestion;
  final String studentAnswer;
  final String correctAnswer;

  /// Null when the writing could not be read.
  final bool? isCorrect;
  final String note;
}

/// Shown when the request cannot reach Gemini.
const photoGradeNetworkMessage =
    'Network request failed, photo grading requires internet.';

/// Gemini 2.5 Flash homework grading. The key is supplied at build time
/// with `--dart-define=GEMINI_API_KEY=...` and is not stored in the app.
class GeminiGradingService {
  GeminiGradingService({String? apiKey, HttpClient? client})
    : apiKey = apiKey ?? const String.fromEnvironment('GEMINI_API_KEY'),
      _client = client ?? HttpClient();

  final String apiKey;
  final HttpClient _client;

  static const _model = 'gemini-2.5-flash';

  Future<List<GradedLine>> grade(Uint8List jpeg) async {
    if (apiKey.isEmpty) {
      throw const GeminiGradeException(
        'Photo grading is not set up on this device.',
      );
    }
    Object? last;
    for (var attempt = 0; attempt < 3; attempt++) {
      try {
        final text = await _request(jpeg);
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

  Future<String> _request(Uint8List jpeg) async {
    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/$_model:generateContent',
    ).replace(queryParameters: {'key': apiKey});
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
{"items":[{"originalQuestion":"","studentAnswer":"","correctAnswer":"","isCorrect":true,"note":""}]}
isCorrect must be true, false, or "unknown".
Use "unknown" when the handwriting cannot be read or is heavily crossed out.
correctAnswer is the right result of originalQuestion.
Leave studentAnswer empty when no answer was written.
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
