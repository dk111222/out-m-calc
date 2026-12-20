import 'dart:convert';
import 'dart:math';

import 'core.dart';

/// Shared by every caller. Do not copy these numbers anywhere else.
const digitDrillConfigSource = '''
{
  "digitMode": 3,
  "count": 50,
  "carrierSideWeight": { "a": 0.6, "b": 0.4 },
  "maxProductDigits": 5,
  "bands": {
    "2": [[10, 39], [10, 69], [10, 89], [10, 99]],
    "3": [[100, 399], [100, 699], [100, 899], [100, 999]],
    "4": [[1000, 3999], [1000, 6999], [1000, 8999], [1000, 9999]]
  },
  "allowDxDMultiplyFromLevel": 2
}
''';

class DigitDrillConfig {
  const DigitDrillConfig({
    required this.digitMode,
    required this.count,
    required this.weightA,
    required this.weightB,
    required this.maxProductDigits,
    required this.allowDxDMultiplyFromLevel,
    required this.bands,
  });

  final int digitMode;
  final int count;
  final double weightA;
  final double weightB;
  final int maxProductDigits;
  final int allowDxDMultiplyFromLevel;
  final Map<int, List<List<int>>> bands;

  static final DigitDrillConfig shared = DigitDrillConfig.parse(
    jsonDecode(digitDrillConfigSource) as Map<String, dynamic>,
  );

  factory DigitDrillConfig.parse(Map<String, dynamic> json) {
    final weight = json['carrierSideWeight'] as Map<String, dynamic>;
    final rawBands = json['bands'] as Map<String, dynamic>;
    final bands = <int, List<List<int>>>{};
    for (final entry in rawBands.entries) {
      final rows = (entry.value as List)
          .map(
            (row) => (row as List).map((value) => value as int).toList(),
          )
          .toList();
      bands[int.parse(entry.key)] = rows;
    }
    return DigitDrillConfig(
      digitMode: json['digitMode'] as int,
      count: json['count'] as int,
      weightA: (weight['a'] as num).toDouble(),
      weightB: (weight['b'] as num).toDouble(),
      maxProductDigits: json['maxProductDigits'] as int,
      allowDxDMultiplyFromLevel: json['allowDxDMultiplyFromLevel'] as int,
      bands: bands,
    );
  }

  (int, int) carrierRange(int digits, int level) {
    final row = bands[digits]![level.clamp(0, 3)];
    var lo = row[0];
    final hi = row[1];
    if (level >= 3) lo = max(lo, (hi * 4 + 4) ~/ 5);
    return (lo, hi);
  }

  int sumCap(int digits) => 2 * tenPow(digits);
}

class DigitOperands {
  const DigitOperands(this.operation, this.a, this.b);

  final String operation;
  final int a;
  final int b;
}

int tenPow(int n) {
  var value = 1;
  for (var i = 0; i < n; i++) {
    value *= 10;
  }
  return value;
}

int digitLen(int n) {
  var value = n.abs();
  var length = 1;
  while (value >= 10) {
    value ~/= 10;
    length += 1;
  }
  return length;
}

String digitKey(String operation, int a, int b) {
  switch (operation) {
    case 'addition':
    case 'multiplication':
      final lo = min(a, b);
      final hi = max(a, b);
      return '$lo,$hi,$operation';
    case 'subtraction':
      return '$a-$b';
    case 'division':
      return '$a/$b';
    default:
      return '$a,$b,$operation';
  }
}

final _plainPrompt = RegExp(r'^(\d+) ([+−×÷]) (\d+)$');

String? plainDigitOperation(String prompt) {
  final match = _plainPrompt.firstMatch(prompt);
  if (match == null) return null;
  return switch (match.group(2)) {
    '+' => 'addition',
    '−' => 'subtraction',
    '×' => 'multiplication',
    _ => 'division',
  };
}

String? plainDigitKey(String prompt) {
  final match = _plainPrompt.firstMatch(prompt);
  if (match == null) return null;
  final operation = plainDigitOperation(prompt);
  if (operation == null) return null;
  return digitKey(
    operation,
    int.parse(match.group(1)!),
    int.parse(match.group(3)!),
  );
}

/// Two-digit-and-up drills. Grade defaults that are still within 20, or
/// one-digit facts, stay on their own generator. Grade 5 mixed is percent,
/// decimal, and fraction, so a saved digit setting must not send it here.
bool digitDrillApplies(SpeedConfig config, String grade) {
  if (canonicalGrade(grade) == '5') return false;
  const operations = {
    'mixed',
    'addition',
    'subtraction',
    'multiplication',
    'division',
  };
  if (!operations.contains(config.operation)) return false;
  final digits = max(config.digitMin, config.digitMax);
  if (digits < 2 || digits > 4) return false;
  final base = speedDefault(grade);
  final custom =
      config.digitMin != base.digitMin || config.digitMax != base.digitMax;
  if (custom) return true;
  final id = canonicalGrade(grade);
  return id == '2' || id == '4';
}

bool hasCarry(int a, int b) {
  var left = a;
  var right = b;
  while (left > 0 || right > 0) {
    if (left % 10 + right % 10 >= 10) return true;
    left ~/= 10;
    right ~/= 10;
  }
  return false;
}

bool hasChainBorrow(int a, int b) {
  var left = a;
  var right = b;
  var borrow = 0;
  var chain = 0;
  while (left > 0 || right > 0) {
    final digit = left % 10 - borrow;
    if (digit < right % 10) {
      chain += 1;
      borrow = 1;
      if (chain >= 2) return true;
    } else {
      chain = 0;
      borrow = 0;
    }
    left ~/= 10;
    right ~/= 10;
  }
  return false;
}

bool containsMiddleZero(int n) {
  final text = n.abs().toString().replaceFirst(RegExp(r'0+$'), '');
  return text.contains('0');
}

bool hasHardFeature(String operation, int a, int b) {
  if (a % 10 == 0 || b % 10 == 0) return true;
  if (containsMiddleZero(a) || containsMiddleZero(b)) return true;
  switch (operation) {
    case 'addition':
      final sum = a + b;
      return containsMiddleZero(sum) || hasCarry(a, b);
    case 'subtraction':
      final difference = a - b;
      return containsMiddleZero(difference) || hasChainBorrow(a, b);
    case 'multiplication':
      return '$a$b${a * b}'.contains('0');
    case 'division':
      if (b == 0 || a % b != 0) return false;
      return '$a$b${a ~/ b}'.contains('0');
    default:
      return false;
  }
}

bool operandsInMode(int digits, int a, int b) {
  final left = digitLen(a);
  final right = digitLen(b);
  if (left < 2 || right < 2 || left > digits || right > digits) return false;
  return max(left, right) == digits;
}

bool operandLegal(
  String operation,
  int digits,
  int a,
  int b,
  DigitDrillConfig config,
) {
  if (!operandsInMode(digits, a, b)) return false;
  switch (operation) {
    case 'addition':
      return a + b <= config.sumCap(digits);
    case 'subtraction':
      return a > b;
    case 'multiplication':
      return digitLen(a * b) <= config.maxProductDigits;
    case 'division':
      if (b == 0 || a % b != 0) return false;
      final quotient = a ~/ b;
      return quotient >= 1 && digitLen(quotient) <= digits - 1;
    default:
      return false;
  }
}

DigitOperands? rollDigitOperands({
  required String operation,
  required int digits,
  required int level,
  required Random rng,
  required Set<String> used,
  DigitDrillConfig? config,
}) {
  final cfg = config ?? DigitDrillConfig.shared;
  final mode = digits.clamp(2, 4);
  final band = level.clamp(0, 3);
  final (lo, hi) = cfg.carrierRange(mode, band);
  if (hi < lo) return null;
  final width = hi - lo + 1;
  final start = rng.nextInt(width);
  final carrierOnA = rng.nextDouble() < cfg.weightA;
  final pair =
      _walk(
        operation,
        mode,
        band,
        lo,
        width,
        start,
        carrierOnA,
        rng,
        used,
        cfg,
      ) ??
      _walk(
        operation,
        mode,
        band,
        lo,
        width,
        start,
        !carrierOnA,
        rng,
        used,
        cfg,
      );
  if (pair == null) return null;
  used.add(digitKey(operation, pair.$1, pair.$2));
  return DigitOperands(operation, pair.$1, pair.$2);
}

(int, int)? _walk(
  String operation,
  int mode,
  int band,
  int lo,
  int width,
  int start,
  bool carrierOnA,
  Random rng,
  Set<String> used,
  DigitDrillConfig cfg,
) {
  for (var step = 0; step < width; step++) {
    final carrier = lo + (start + step) % width;
    final pair = _pairFor(
      operation: operation,
      digits: mode,
      level: band,
      carrier: carrier,
      carrierOnA: carrierOnA,
      rng: rng,
      used: used,
      config: cfg,
    );
    if (pair != null) return pair;
  }
  return null;
}

(int, int)? _pairFor({
  required String operation,
  required int digits,
  required int level,
  required int carrier,
  required bool carrierOnA,
  required Random rng,
  required Set<String> used,
  required DigitDrillConfig config,
}) {
  switch (operation) {
    case 'subtraction':
      return _subtraction(
        digits,
        level,
        carrier,
        carrierOnA,
        rng,
        used,
        config,
      );
    case 'multiplication':
      return _multiplication(
        digits,
        level,
        carrier,
        carrierOnA,
        rng,
        used,
        config,
      );
    case 'division':
      return _division(digits, level, carrier, carrierOnA, rng, used, config);
    default:
      return _addition(
        digits,
        level,
        carrier,
        carrierOnA,
        rng,
        used,
        config,
      );
  }
}

(int, int)? _addition(
  int digits,
  int level,
  int carrier,
  bool carrierOnA,
  Random rng,
  Set<String> used,
  DigitDrillConfig config,
) {
  final other = _scan(
    10,
    min(tenPow(digits) - 1, config.sumCap(digits) - carrier),
    level,
    rng,
    (other) {
      final a = carrierOnA ? carrier : other;
      final b = carrierOnA ? other : carrier;
      return operandLegal('addition', digits, a, b, config) &&
          (level < 3 || hasHardFeature('addition', a, b)) &&
          !used.contains(digitKey('addition', a, b));
    },
  );
  if (other == null) return null;
  return carrierOnA ? (carrier, other) : (other, carrier);
}

(int, int)? _subtraction(
  int digits,
  int level,
  int carrier,
  bool carrierOnA,
  Random rng,
  Set<String> used,
  DigitDrillConfig config,
) {
  if (carrierOnA) {
    if (carrier <= 10) return null;
    final other = _scan(10, min(carrier - 1, tenPow(digits) - 1), level, rng, (
      other,
    ) {
      return operandLegal('subtraction', digits, carrier, other, config) &&
          (level < 3 || hasHardFeature('subtraction', carrier, other)) &&
          !used.contains(digitKey('subtraction', carrier, other));
    });
    if (other == null) return null;
    return (carrier, other);
  }
  if (carrier >= tenPow(digits) - 1) return null;
  final minuend = _scan(carrier + 1, tenPow(digits) - 1, level, rng, (value) {
    return operandLegal('subtraction', digits, value, carrier, config) &&
        (level < 3 || hasHardFeature('subtraction', value, carrier)) &&
        !used.contains(digitKey('subtraction', value, carrier));
  });
  if (minuend == null) return null;
  return (minuend, carrier);
}

(int, int)? _multiplication(
  int digits,
  int level,
  int carrier,
  bool carrierOnA,
  Random rng,
  Set<String> used,
  DigitDrillConfig config,
) {
  final productLimit = tenPow(config.maxProductDigits) - 1;
  if (carrier == 0 || carrier > productLimit ~/ 10) return null;
  var otherHi = min(tenPow(digits) - 1, productLimit ~/ carrier);
  if (digits >= 3 && level < config.allowDxDMultiplyFromLevel) {
    otherHi = min(otherHi, tenPow(digits - 1) - 1);
  }
  final other = _scan(10, otherHi, level, rng, (other) {
    final a = carrierOnA ? carrier : other;
    final b = carrierOnA ? other : carrier;
    final sameWidth =
        digits >= 3 &&
        level < config.allowDxDMultiplyFromLevel &&
        digitLen(a) == digits &&
        digitLen(b) == digits;
    return !sameWidth &&
        operandLegal('multiplication', digits, a, b, config) &&
        (level < 3 || hasHardFeature('multiplication', a, b)) &&
        !used.contains(digitKey('multiplication', a, b));
  });
  if (other == null) return null;
  return carrierOnA ? (carrier, other) : (other, carrier);
}

(int, int)? _division(
  int digits,
  int level,
  int carrier,
  bool carrierOnA,
  Random rng,
  Set<String> used,
  DigitDrillConfig config,
) {
  final pairs = <(int, int)>[];
  if (carrierOnA) {
    for (final divisor in _divisors(carrier, digits)) {
      pairs.add((carrier, divisor));
    }
  } else {
    final quotientLimit = tenPow(digits - 1) - 1;
    final dividendLimit = tenPow(digits) - 1;
    final hi = min(quotientLimit, dividendLimit ~/ carrier);
    // Quotient 1 makes the dividend equal the divisor.
    for (var quotient = 2; quotient <= hi; quotient++) {
      pairs.add((carrier * quotient, carrier));
    }
  }
  final open = [
    for (final pair in pairs)
      if (operandLegal('division', digits, pair.$1, pair.$2, config) &&
          (level < 3 || hasHardFeature('division', pair.$1, pair.$2)) &&
          !used.contains(digitKey('division', pair.$1, pair.$2)))
        pair,
  ];
  if (open.isEmpty) return null;
  return open[rng.nextInt(open.length)];
}

List<int> _divisors(int dividend, int digits) {
  final quotientLimit = tenPow(digits - 1) - 1;
  final divisors = <int>[];
  final hi = min(quotientLimit, dividend ~/ 10);
  // Quotient 1 makes the divisor equal the dividend.
  for (var quotient = 2; quotient <= hi; quotient++) {
    if (dividend % quotient != 0) continue;
    final divisor = dividend ~/ quotient;
    if (digitLen(divisor) < 2 || digitLen(divisor) > digits) continue;
    if (digitLen(quotient) > digits - 1) continue;
    divisors.add(divisor);
  }
  return divisors;
}

/// Walks the next legal partner. A used key is skipped; it is not replaced
/// by another random draw of the same slot.
int? _scan(
  int lo,
  int hi,
  int level,
  Random rng,
  bool Function(int value) accept,
) {
  if (hi < lo) return null;
  if (level >= 3) {
    final start = lo % 10 == 0 ? lo : lo + (10 - lo % 10);
    if (start > hi || start < 10) return null;
    final count = ((hi - start) ~/ 10) + 1;
    final offset = rng.nextInt(count);
    for (var step = 0; step < count; step++) {
      final value = start + ((offset + step) % count) * 10;
      if (accept(value)) return value;
    }
    return null;
  }
  final width = hi - lo + 1;
  final offset = rng.nextInt(width);
  for (var step = 0; step < width; step++) {
    final value = lo + (offset + step) % width;
    if (accept(value)) return value;
  }
  return null;
}
