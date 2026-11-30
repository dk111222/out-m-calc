/// Plain-language steps for one missed problem.
class MistakeReview {
  const MistakeReview({required this.equation, required this.steps});

  final String equation;
  final List<String> steps;
}

/// Turns a stored prompt into a big equation and two short spoken steps.
///
/// Addition counts up. Subtraction counts back. Other problems get one short
/// sentence and the stored answer, so the dialog never invents a wrong path.
MistakeReview mistakeReview(String question, String rightAnswer) {
  final raw = question.trim();
  final answer = rightAnswer.trim();
  final equation = raw.contains('=') || raw.contains('?') ? raw : '$raw = ?';
  return MistakeReview(equation: equation, steps: _steps(raw, answer));
}

List<String> _steps(String raw, String answer) {
  final (left, right) = _split(raw);
  final binary = _binary.firstMatch(left);
  if (binary != null && (right == '?' || right.isEmpty || right == answer)) {
    return _operate(
      int.parse(binary.group(1)!),
      binary.group(2)!,
      int.parse(binary.group(3)!),
      answer,
    );
  }
  final missingRight = _missingRight.firstMatch(left);
  if (missingRight != null) {
    final start = int.parse(missingRight.group(1)!);
    final op = missingRight.group(2)!;
    final target = int.tryParse(right);
    final hops = int.tryParse(answer);
    if (target != null && hops != null && hops >= 0) {
      if (op == '+' && start + hops == target) {
        return _add(start, hops, target);
      }
      if (op == '-' && start - hops == target) {
        return _subtract(start, hops, target);
      }
    }
  }
  final missingLeft = _missingLeft.firstMatch(left);
  if (missingLeft != null) {
    final op = missingLeft.group(1)!;
    final known = int.parse(missingLeft.group(2)!);
    final target = int.tryParse(right);
    final hidden = int.tryParse(answer);
    if (target != null && hidden != null) {
      if (op == '+' && hidden + known == target) {
        return _add(known, hidden, target, sentence: '$hidden plus $known');
      }
      if (op == '-' && hidden - known == target) {
        return _subtract(hidden, known, target);
      }
    }
  }
  return _fallback(answer);
}

List<String> _operate(int a, String op, int b, String answer) {
  if (op == '+' && b < 0) return _operate(a, '-', -b, answer);
  if (op == '-' && b < 0) return _operate(a, '+', -b, answer);
  if (op == '+' && b >= 0 && '${a + b}' == answer) return _add(a, b, a + b);
  if (op == '-' && b >= 0 && '${a - b}' == answer) {
    return _subtract(a, b, a - b);
  }
  if (op == '*' && '${a * b}' == answer) {
    return [
      'Step 1: Make $a groups of $b.',
      'Step 2: $a times $b equals ${a * b}.',
    ];
  }
  if (op == '/' && b != 0 && a % b == 0 && '${a ~/ b}' == answer) {
    return [
      'Step 1: Share $a into $b equal groups.',
      'Step 2: $a shared by $b equals ${a ~/ b}.',
    ];
  }
  return _fallback(answer);
}

List<String> _add(int start, int hops, int sum, {String? sentence}) {
  return [
    _count(up: true, start: start, hops: hops),
    'Step 2: ${sentence ?? '$start plus $hops'} equals $sum.',
  ];
}

List<String> _subtract(int start, int hops, int left) {
  return [
    _count(up: false, start: start, hops: hops),
    'Step 2: $start minus $hops equals $left.',
  ];
}

String _count({required bool up, required int start, required int hops}) {
  final way = up ? 'up' : 'back';
  if (hops <= 0) {
    return 'Step 1: Start at $start. Stay on $start.';
  }
  final word = hops == 1 ? 'number' : 'numbers';
  final land = up ? start + hops : start - hops;
  if (hops > 10) {
    return 'Step 1: Start at $start, count $way $hops $word. You land on $land.';
  }
  final spoken = [for (var i = 1; i <= hops; i++) up ? start + i : start - i];
  return 'Step 1: Start at $start, count $way $hops $word: ${spoken.join(', ')}.';
}

List<String> _fallback(String answer) {
  return [
    'Step 1: Read the problem one more time.',
    'Step 2: The answer is $answer.',
  ];
}

(String, String) _split(String raw) {
  final normalized = raw
      .trim()
      .replaceAll('−', '-')
      .replaceAll('–', '-')
      .replaceAll('—', '-')
      .replaceAll('×', '*')
      .replaceAll('÷', '/');
  final equals = normalized.indexOf('=');
  if (equals < 0) return (normalized, '?');
  return (
    normalized.substring(0, equals).trim(),
    normalized.substring(equals + 1).trim(),
  );
}

final _binary = RegExp(r'^(-?\d+)\s*([+\-*/])\s*(-?\d+)$');
final _missingRight = RegExp(r'^(-?\d+)\s*([+\-])\s*\?$');
final _missingLeft = RegExp(r'^\?\s*([+\-])\s*(-?\d+)$');
