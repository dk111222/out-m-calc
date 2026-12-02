import 'core.dart';

/// Reads one MyScript math export as a numeric draft.
///
/// The math recognizer returns LaTeX. Practice only accepts an integer, a
/// negative, a decimal, or a single fraction, at most 8 characters.
String? readMathLatex(String raw) {
  final draft = _draft(raw);
  if (draft == null || draft.length > 8) return null;
  return pickInkAnswer([draft]);
}

/// A digit stroke may come back as LaTeX or as a lookalike letter.
String? readHandwritingResult(String raw) {
  return readMathLatex(raw) ?? pickInkAnswer([raw]);
}

String? _draft(String raw) {
  final text = _normalize(raw);
  if (text.isEmpty) return null;
  final cursor = _Cursor(text);
  final value = _signed(cursor);
  if (value == null || !cursor.done) return null;
  return value;
}

String _normalize(String raw) {
  var text = raw.trim();
  if (text.length >= 4 && text.startsWith(r'$$') && text.endsWith(r'$$')) {
    text = text.substring(2, text.length - 2);
  } else if (text.length >= 2 && text.startsWith(r'$') && text.endsWith(r'$')) {
    text = text.substring(1, text.length - 1);
  }
  text = text
      .replaceAll(r'\left', '')
      .replaceAll(r'\right', '')
      .replaceAll(r'\minus', '-')
      .replaceAll(RegExp(r'\\[,;:! ]'), '')
      .replaceAll(RegExp(r'\s+'), '')
      .replaceAll('{,}', '.')
      .replaceAll('{.}', '.');
  final equals = text.lastIndexOf('=');
  if (equals >= 0) text = text.substring(equals + 1);
  return text;
}

class _Cursor {
  _Cursor(this.text);

  final String text;
  int index = 0;

  bool get done => index >= text.length;
  String get char => text[index];

  bool startsWith(String value) {
    return text.startsWith(value, index);
  }
}

String? _signed(_Cursor cursor) {
  var negative = false;
  while (!cursor.done && (cursor.char == '+' || cursor.char == '-')) {
    if (cursor.char == '-') negative = !negative;
    cursor.index++;
  }
  final body = _body(cursor);
  if (body == null) return null;
  if (!negative) return body;
  if (body.startsWith('-')) return body.substring(1);
  return '-$body';
}

String? _body(_Cursor cursor) {
  if (cursor.done) return null;
  if (_fracAt(cursor)) return _fraction(cursor);
  if (cursor.char == '{' || cursor.char == '(') return _group(cursor);
  if (cursor.char != '.' && !_digit(cursor.char)) return null;
  final number = _number(cursor);
  if (number == null) return null;
  if (!_fracAt(cursor)) return number;
  final fraction = _fraction(cursor);
  return _mixed(number, fraction);
}

bool _fracAt(_Cursor cursor) {
  return cursor.startsWith(r'\frac') ||
      cursor.startsWith(r'\dfrac') ||
      cursor.startsWith(r'\tfrac');
}

String? _fraction(_Cursor cursor) {
  if (cursor.startsWith(r'\dfrac') || cursor.startsWith(r'\tfrac')) {
    cursor.index += 6;
  } else if (cursor.startsWith(r'\frac')) {
    cursor.index += 5;
  } else {
    return null;
  }
  final numerator = _group(cursor);
  final denominator = _group(cursor);
  if (numerator == null || denominator == null) return null;
  return _slash(numerator, denominator);
}

String? _group(_Cursor cursor) {
  if (cursor.done) return null;
  final open = cursor.char;
  if (open != '{' && open != '(') return null;
  final close = open == '{' ? '}' : ')';
  cursor.index++;
  final value = _signed(cursor);
  if (value == null || cursor.done || cursor.char != close) return null;
  cursor.index++;
  return value;
}

String? _number(_Cursor cursor) {
  final start = cursor.index;
  while (!cursor.done && _digit(cursor.char)) {
    cursor.index++;
  }
  if (!cursor.done && cursor.char == '.') {
    cursor.index++;
    final afterDot = cursor.index;
    while (!cursor.done && _digit(cursor.char)) {
      cursor.index++;
    }
    if (cursor.index == afterDot) return null;
  }
  if (cursor.index == start) return null;
  final text = cursor.text.substring(start, cursor.index);
  if (text.startsWith('.')) return '0$text';
  return text;
}

String? _slash(String numerator, String denominator) {
  final left = _integer(numerator);
  final right = _integer(denominator);
  if (left == null || right == null || right == 0) return null;
  final sign = left < 0 == right < 0 ? '' : '-';
  return '$sign${left.abs()}/${right.abs()}';
}

String? _mixed(String whole, String? fraction) {
  if (fraction == null || whole.contains('.')) return null;
  final match = RegExp(r'^(\d+)/(\d+)$').firstMatch(fraction);
  final value = int.tryParse(whole);
  if (match == null || value == null) return null;
  final numerator = int.parse(match.group(1)!);
  final denominator = int.parse(match.group(2)!);
  return '${value * denominator + numerator}/$denominator';
}

int? _integer(String text) {
  if (!RegExp(r'^-?\d+$').hasMatch(text)) return null;
  return int.tryParse(text);
}

bool _digit(String char) {
  final code = char.codeUnitAt(0);
  return code >= 48 && code <= 57;
}
