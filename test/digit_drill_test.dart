import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:stepmath/domain/core.dart';
import 'package:stepmath/domain/digit_drill.dart';
import 'package:stepmath/domain/engine.dart';
import 'package:stepmath/domain/machines.dart';

void main() {
  test('digit drill config is the one shared json file', () {
    final file = File('assets/drills/digit_drill.json').readAsStringSync();
    expect(jsonDecode(file), jsonDecode(digitDrillConfigSource));
    expect(DigitDrillConfig.shared.weightA, 0.6);
    expect(DigitDrillConfig.shared.weightB, 0.4);
    expect(DigitDrillConfig.shared.maxProductDigits, 5);
    expect(DigitDrillConfig.shared.allowDxDMultiplyFromLevel, 2);
    expect(DigitDrillConfig.shared.count, 50);
  });

  test('a digit mode never emits a one-digit operand or a short pair', () {
    const operations = ['addition', 'subtraction', 'multiplication', 'division'];
    for (final digits in [2, 3, 4]) {
      for (final operation in operations) {
        for (final level in [0, 1, 2, 3]) {
          final config = SpeedConfig(
            operation: operation,
            digitMin: digits,
            digitMax: digits,
            limitMode: 'count',
            limitValue: 30,
          );
          final rng = Random(digits * 10 + level);
          final used = <String>{};
          final items = <Problem>[];
          for (var i = 0; i < 30; i++) {
            final before = used.length;
            final problem = nextDigitProblem(
              config,
              '2',
              rng,
              level: level,
              used: used,
            );
            if (used.length == before) break;
            items.add(problem);
          }
          expect(items, isNotEmpty, reason: '$operation D$digits L$level');
          if (operation != 'division') {
            expect(items, hasLength(30), reason: '$operation D$digits L$level');
          }
          final keys = <String>{};
          final (lo, hi) = DigitDrillConfig.shared.carrierRange(digits, level);
          for (final item in items) {
            final pair = _pair(item.prompt);
            expect(pair, isNotNull, reason: item.prompt);
            final (a, b, op) = pair!;
            expect(op, operation, reason: item.prompt);
            expect(digitLen(a), inInclusiveRange(2, digits), reason: item.prompt);
            expect(digitLen(b), inInclusiveRange(2, digits), reason: item.prompt);
            expect(max(digitLen(a), digitLen(b)), digits, reason: item.prompt);
            expect(
              _inBand(a, lo, hi, digits) || _inBand(b, lo, hi, digits),
              isTrue,
              reason: item.prompt,
            );
            expect(
              operandLegal(operation, digits, a, b, DigitDrillConfig.shared),
              isTrue,
              reason: item.prompt,
            );
            if (level >= 3) {
              expect(hasHardFeature(operation, a, b), isTrue, reason: item.prompt);
            }
            if (operation == 'multiplication' &&
                digits >= 3 &&
                level < 2) {
              expect(
                digitLen(a) == digits && digitLen(b) == digits,
                isFalse,
                reason: item.prompt,
              );
            }
            expect(item.finalAnswer, _expectedAnswer(operation, a, b));
            expect(keys.add(digitKey(operation, a, b)), isTrue, reason: item.prompt);
          }
        }
      }
    }
  });

  test('grade 5 mixed keeps a question when digits were saved higher', () {
    final config = speedDefault('5').copyWith(digitMin: 2, digitMax: 2);
    expect(digitDrillApplies(config, '5'), isFalse);
    final items = buildSpeedQueue(config, '5', Random(1));
    expect(items, hasLength(20));
    for (final item in items) {
      expect(item.prompt.trim(), isNotEmpty);
      expect(
        item.prompt.contains('%') ||
            item.prompt.contains('.') ||
            item.prompt.contains('/'),
        isTrue,
        reason: item.prompt,
      );
    }
  });

  test('grade defaults that are two digits no longer mix in one-digit facts', () {
    final second = buildSpeedQueue(speedDefault('2'), '2', Random(2));
    final fourth = buildSpeedQueue(speedDefault('4'), '4', Random(4));
    expect(second, hasLength(20));
    expect(fourth, hasLength(20));
    for (final item in [...second, ...fourth]) {
      final pair = _pair(item.prompt)!;
      expect(digitLen(pair.$1), 2, reason: item.prompt);
      expect(digitLen(pair.$2), 2, reason: item.prompt);
    }
  });

  test('the next round moves one level after finished daily or speed rounds', () {
    const start = PracticeLevel();
    final once = start.afterRound(correct: 10, answered: 10);
    final twice = once.afterRound(correct: 8, answered: 8);
    expect(twice.level, 0);
    expect(twice.perfectStreak, 2);
    final raised = twice.afterRound(correct: 8, answered: 8);
    expect(raised.level, 1);
    expect(raised.perfectStreak, 0);

    final capped = const PracticeLevel(
      level: 3,
      perfectStreak: 2,
    ).afterRound(correct: 5, answered: 5);
    expect(capped.level, 3);

    final half = raised.afterRound(correct: 5, answered: 10);
    expect(half.level, 1);
    expect(half.perfectStreak, 0);
    expect(half.lowStreak, 0);

    final lowOnce = half.afterRound(correct: 4, answered: 10);
    expect(lowOnce.level, 1);
    expect(lowOnce.lowStreak, 1);
    final lowered = lowOnce.afterRound(correct: 0, answered: 10);
    expect(lowered.level, 0);
    expect(lowered.lowStreak, 0);

    final floored = const PracticeLevel(
      lowStreak: 1,
    ).afterRound(correct: 1, answered: 4);
    expect(floored.level, 0);

    var during = SpeedView.start(
      learnerId: 'child',
      grade: '2',
      config: speedDefault('2').copyWith(operation: 'addition'),
      items: [speedAdd(12, 13), speedAdd(14, 15), speedAdd(16, 17)],
      previousBest: 0,
      level: 1,
    );
    during = _answer(during);
    during = _answer(during);
    during = _answer(during);
    expect(during.level, 1);
    expect(during.items[2].prompt, '16 + 17');
  });

  test('a later daily round hardens arithmetic and keeps special problems', () {
    final items = [
      speedAdd(12, 13),
      speedAdd(8, 2),
      hundredMore(240),
    ];
    final next = retargetDigitTail(
      SpeedView.start(
        learnerId: 'child',
        grade: '2',
        config: speedDefault('2'),
        items: items,
        previousBest: 0,
        recordType: 'daily',
        level: 1,
      ),
      0,
      1,
      Random(3),
    );
    expect(next[1].prompt, isNot('8 + 2'));
    expect(digitLen(int.parse(RegExp(r'^(\d+)').firstMatch(next[1].prompt)!.group(1)!)), greaterThanOrEqualTo(2));
    expect(next[2].prompt, '240 + 100');
    expect(next[2].trickId, 'g2-hundred-more');
    expect(practiceLevelTrack('daily'), 'daily');
    expect(practiceLevelTrack('speed'), 'speed');
    expect(practiceLevelTrack('fact:doubles'), isNull);
  });
}

(int, int, String)? _pair(String prompt) {
  final match = RegExp(r'^(\d+) ([+−×÷]) (\d+)$').firstMatch(prompt);
  if (match == null) return null;
  final operation = switch (match.group(2)) {
    '+' => 'addition',
    '−' => 'subtraction',
    '×' => 'multiplication',
    _ => 'division',
  };
  return (
    int.parse(match.group(1)!),
    int.parse(match.group(3)!),
    operation,
  );
}

bool _inBand(int value, int lo, int hi, int digits) {
  return digitLen(value) == digits && value >= lo && value <= hi;
}

String _expectedAnswer(String operation, int a, int b) {
  return switch (operation) {
    'subtraction' => '${a - b}',
    'multiplication' => '${a * b}',
    'division' => '${a ~/ b}',
    _ => '${a + b}',
  };
}

SpeedView _answer(SpeedView view) {
  var next = view.copy(locked: false);
  for (final digit in next.current!.finalAnswer.split('')) {
    next = speedKey(next, digit).view;
  }
  return speedSubmit(next).view;
}
