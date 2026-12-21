import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

/// Product rules that do not depend on Flutter or Hive.

const correctAdvance = Duration(milliseconds: 90);

const grades = ['K', '1', '2', '3', '4', '5'];

/// Profiles saved while the app used three bands map back onto a grade.
String canonicalGrade(String grade) {
  switch (grade) {
    case 'basic':
      return '1';
    case 'middle':
      return '3';
    case 'advanced':
      return '5';
    default:
      return grades.contains(grade) ? grade : '1';
  }
}

String gradeLabel(String grade, {String language = 'zh'}) {
  final zh = language != 'en';
  switch (canonicalGrade(grade)) {
    case 'K':
      return zh ? '幼儿园' : 'Kindergarten';
    case '1':
      return zh ? '一年级' : 'Grade 1';
    case '2':
      return zh ? '二年级' : 'Grade 2';
    case '3':
      return zh ? '三年级' : 'Grade 3';
    case '4':
      return zh ? '四年级' : 'Grade 4';
    case '5':
      return zh ? '五年级' : 'Grade 5';
    default:
      return zh ? '一年级' : 'Grade 1';
  }
}

SpeedConfig speedForLevel(SpeedConfig config, String grade) {
  if (operationsFor(grade).contains(config.operation)) return config;
  return config.copyWith(operation: 'mixed');
}

/// Problem counts the speed setup can keep. The default is still 20.
const speedCountSteps = [10, 20, 30, 40, 60];

/// Last speed setup for this grade. A missing or retired count falls back to 20.
SpeedConfig speedSetupFor(SpeedConfig? saved, String grade) {
  final base = speedForLevel(saved ?? speedDefault(grade), grade);
  final count = speedCountSteps.contains(base.limitValue)
      ? base.limitValue
      : 20;
  final minDigit = base.digitMin.clamp(1, 4);
  final maxDigit = max(minDigit, base.digitMax.clamp(1, 4));
  return SpeedConfig(
    operation: base.operation,
    digitMin: minDigit,
    digitMax: maxDigit,
    limitMode: 'count',
    limitValue: count,
  );
}

List<String> operationsFor(String grade) {
  switch (canonicalGrade(grade)) {
    case '3':
    case '4':
      return const [
        'mixed',
        'addition',
        'subtraction',
        'multiplication',
        'division',
      ];
    case '5':
      return const ['mixed', 'percent', 'decimal', 'fraction'];
    default:
      return const ['mixed', 'addition', 'subtraction'];
  }
}

String operationLabel(String operation, {String language = 'zh'}) {
  final zh = language != 'en';
  switch (operation) {
    case 'addition':
      return zh ? '加法' : 'Addition';
    case 'subtraction':
      return zh ? '减法' : 'Subtraction';
    case 'multiplication':
      return zh ? '乘法' : 'Multiplication';
    case 'division':
      return zh ? '除法' : 'Division';
    case 'percent':
      return zh ? '百分数' : 'Percent';
    case 'decimal':
      return zh ? '小数' : 'Decimals';
    case 'fraction':
      return zh ? '分数' : 'Fractions';
    case 'mixed':
      return zh ? '混合' : 'Mixed';
    default:
      return operation;
  }
}

DateTime dateOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);

String formatYmd(DateTime value) {
  final d = dateOnly(value);
  final m = d.month.toString().padLeft(2, '0');
  final day = d.day.toString().padLeft(2, '0');
  return '${d.year}-$m-$day';
}

DateTime parseYmd(String value) {
  final parts = value.split('-');
  return DateTime(
    int.parse(parts[0]),
    int.parse(parts[1]),
    int.parse(parts[2]),
  );
}

DateTime _civil(String ymd) {
  final parts = ymd.split('-');
  return DateTime.utc(
    int.parse(parts[0]),
    int.parse(parts[1]),
    int.parse(parts[2]),
  );
}

String addDays(String ymd, int days) {
  final next = _civil(ymd).add(Duration(days: days));
  final month = next.month.toString().padLeft(2, '0');
  final day = next.day.toString().padLeft(2, '0');
  return '${next.year}-$month-$day';
}

int dayGap(String from, String to) =>
    _civil(to).difference(_civil(from)).inDays;

String weekKey(DateTime value) {
  final day = dateOnly(value);
  return formatYmd(day.subtract(Duration(days: day.weekday - 1)));
}

String formatNum(num value) {
  final number = value.toDouble();
  if ((number - number.round()).abs() < 1e-9) {
    return number.round().toString();
  }
  final fixed = number.toStringAsFixed(2);
  if (fixed.endsWith('0')) return number.toStringAsFixed(1);
  return fixed;
}

double? _parseAmount(String raw) {
  final text = raw.trim();
  final pair = _fractionPair(text);
  if (pair != null) return pair.$1 / pair.$2;
  return double.tryParse(text);
}

/// Numerator and denominator written as `3,5` or `3/5`.
(int, int)? _fractionPair(String raw) {
  final match = RegExp(r'^(-?)(\d+)[,/](\d+)$').firstMatch(raw.trim());
  if (match == null) return null;
  final denominator = int.parse(match.group(3)!);
  if (denominator == 0) return null;
  final numerator = int.parse(match.group(2)!);
  return (match.group(1) == '-' ? -numerator : numerator, denominator);
}

bool sameNumber(String user, String expected) {
  final wanted = _fractionPair(expected);
  if (wanted != null) {
    final given = _fractionPair(user);
    // 9/10 + 7/10 is 16/10, and 8/5 is the same amount.
    if (given != null && given.$1 * wanted.$2 == wanted.$1 * given.$2) {
      return true;
    }
    if (wanted.$1 % wanted.$2 == 0) {
      final whole = wanted.$1 / wanted.$2;
      final left = _parseAmount(user);
      return left != null && (left - whole).abs() < 0.001;
    }
    return false;
  }
  final left = _parseAmount(user);
  final right = _parseAmount(expected);
  if (left == null || right == null) return false;
  return (left - right).abs() < 0.001;
}

/// A same-denominator fraction sum or difference, answered as numerator, denominator.
bool fractionResult(String prompt) {
  return RegExp(r'^\d+/\d+\s[+−]\s\d+/\d+$').hasMatch(prompt.trim());
}

/// At most 8 characters: digits, one decimal, or one fraction, with an optional minus.
bool legalDraft(String value) {
  if (value.length > 8) return false;
  if (RegExp(r'^-?\d*\.?\d*$').hasMatch(value)) return true;
  if (RegExp(r'^-?\d+/\d+$').hasMatch(value)) return true;
  if (RegExp(r'^\d+/\d*$').hasMatch(value)) return true;
  return RegExp(r'^\d+,\d*$').hasMatch(value);
}

/// Reads one recognition candidate as a numeric draft.
///
/// A whole word is rejected. A single lookalike letter, or a short mix of
/// digits and lookalikes such as "1O", becomes a number.
String readHandAnswer(String raw) {
  final compact = raw
      .replaceAll(RegExp(r'\s+'), '')
      .replaceAll('−', '-')
      .replaceAll('–', '-')
      .replaceAll('／', '/')
      .replaceAll('\\', '/');
  if (compact.isEmpty) return '';
  const single = {
    'O': '0',
    'o': '0',
    'Q': '0',
    'D': '0',
    'I': '1',
    'l': '1',
    '|': '1',
    'i': '1',
    'Z': '2',
    'z': '2',
    'S': '5',
    's': '5',
    'b': '6',
    'G': '6',
    'T': '7',
    'B': '8',
    'g': '9',
    'q': '9',
  };
  if (compact.length == 1) {
    if (RegExp(r'^\d$').hasMatch(compact)) return compact;
    return single[compact] ?? '';
  }
  const lookalikes = {
    'O': '0',
    'o': '0',
    'l': '1',
    'I': '1',
    '|': '1',
    '·': '.',
    '。': '.',
  };
  final buffer = StringBuffer();
  var dotted = false;
  var slashed = false;
  for (final ch in compact.split('')) {
    final mapped = lookalikes[ch] ?? ch;
    if (mapped == '-') {
      if (buffer.isNotEmpty) return '';
      buffer.write('-');
      continue;
    }
    if (mapped == '/') {
      if (slashed || dotted || buffer.isEmpty || buffer.toString() == '-') {
        return '';
      }
      slashed = true;
      buffer.write('/');
      continue;
    }
    if (mapped == ',' || mapped == '，') {
      if (slashed || dotted || buffer.isEmpty || buffer.toString() == '-') {
        return '';
      }
      slashed = true;
      buffer.write(',');
      continue;
    }
    if (mapped == '.') {
      if (dotted || slashed) return '';
      dotted = true;
      if (buffer.isEmpty || buffer.toString() == '-') buffer.write('0');
    } else if (!RegExp(r'^\d$').hasMatch(mapped)) {
      return '';
    }
    if (buffer.length >= 8) break;
    buffer.write(mapped);
  }
  final text = buffer.toString();
  if (text.isEmpty ||
      text == '-' ||
      text == '.' ||
      text == '-.' ||
      text == '0.' ||
      text == '-0.' ||
      text.endsWith('/') ||
      text.endsWith(',')) {
    return '';
  }
  return text;
}

/// First candidate that reads as a number, in the order the model returned.
String? pickInkAnswer(Iterable<String> candidates) {
  for (final raw in candidates) {
    final answer = readHandAnswer(raw);
    if (answer.isNotEmpty && legalDraft(answer)) return answer;
  }
  return null;
}

/// Returns the next draft, the same draft for delete-on-empty, or null when
/// the key must be ignored.
String? applyKey(String current, String key) {
  if (key == 'delete') {
    if (current.isEmpty) return current;
    return current.substring(0, current.length - 1);
  }
  if (current.length >= 8) return null;
  if (key == '.') {
    if (current.contains('.') ||
        current.contains(',') ||
        current.contains('/')) {
      return null;
    }
    if (current.isEmpty) return '0.';
    return '$current.';
  }
  if (key == '/' || key == ',') {
    if (current.contains(',') ||
        current.contains('.') ||
        current.contains('/')) {
      return null;
    }
    if (!RegExp(r'^\d+$').hasMatch(current)) return null;
    return '$current$key';
  }
  if (key.length != 1 || key.codeUnitAt(0) < 48 || key.codeUnitAt(0) > 57) {
    return null;
  }
  if (current == '0') return key;
  return current + key;
}

class MasteryScore {
  const MasteryScore({
    required this.rate,
    required this.window,
    required this.correctInWindow,
    required this.mastered,
    required this.consecutive,
  });

  final double rate;
  final int window;
  final int correctInWindow;
  final bool mastered;
  final int consecutive;
}

MasteryScore scoreFinals(
  List<bool> previousOldestFirst, {
  required bool latestCorrect,
  required int previousConsecutive,
}) {
  final all = [...previousOldestFirst, latestCorrect];
  final window = all.length > 20 ? all.sublist(all.length - 20) : all;
  final correct = window.where((item) => item).length;
  final rate = window.isEmpty ? 0.0 : correct / window.length;
  return MasteryScore(
    rate: rate,
    window: window.length,
    correctInWindow: correct,
    mastered: window.length >= 20 && rate + 1e-9 >= 0.90,
    consecutive: latestCorrect ? previousConsecutive + 1 : 0,
  );
}

class StreakState {
  const StreakState({
    required this.count,
    required this.lastDate,
    required this.skipWeek,
    required this.skipUsed,
    required this.notice,
    required this.changed,
  });

  final int count;
  final String? lastDate;
  final String? skipWeek;
  final bool skipUsed;
  final String? notice;
  final bool changed;
}

StreakState rollStreak({
  required int count,
  required String? lastDate,
  required String? skipWeek,
  required bool skipUsed,
  required String? notice,
  required String today,
  required String thisWeek,
}) {
  var used = skipWeek == thisWeek && skipUsed;
  if (lastDate == null || lastDate == today) {
    if (skipWeek == thisWeek) {
      return StreakState(
        count: count,
        lastDate: lastDate,
        skipWeek: skipWeek,
        skipUsed: used,
        notice: notice,
        changed: false,
      );
    }
    return StreakState(
      count: count,
      lastDate: lastDate,
      skipWeek: thisWeek,
      skipUsed: false,
      notice: notice,
      changed: true,
    );
  }
  final gap = dayGap(lastDate, today);
  if (gap <= 1) {
    return StreakState(
      count: count,
      lastDate: lastDate,
      skipWeek: thisWeek,
      skipUsed: used && skipWeek == thisWeek,
      notice: notice,
      changed: skipWeek != thisWeek,
    );
  }
  if (gap == 2 && !used) {
    return StreakState(
      count: count,
      lastDate: addDays(today, -1),
      skipWeek: thisWeek,
      skipUsed: true,
      notice: 'held',
      changed: true,
    );
  }
  return StreakState(
    count: 0,
    lastDate: null,
    skipWeek: thisWeek,
    skipUsed: false,
    notice: count == 0 ? null : 'reset',
    changed: true,
  );
}

StreakState completeStreak({
  required int count,
  required String? lastDate,
  required String? skipWeek,
  required bool skipUsed,
  required String today,
  required String thisWeek,
}) {
  if (lastDate == today) {
    return StreakState(
      count: count,
      lastDate: lastDate,
      skipWeek: thisWeek,
      skipUsed: skipUsed,
      notice: null,
      changed: false,
    );
  }
  return StreakState(
    count: lastDate == null ? 1 : count + 1,
    lastDate: today,
    skipWeek: thisWeek,
    skipUsed: skipWeek == thisWeek && skipUsed,
    notice: null,
    changed: true,
  );
}

bool reviewIsDue({
  required String? masteredOn,
  required int offsetDays,
  required String today,
  required bool done,
}) {
  if (done || masteredOn == null) return false;
  return today.compareTo(addDays(masteredOn, offsetDays)) >= 0;
}

class SpeedConfig {
  const SpeedConfig({
    required this.operation,
    required this.digitMin,
    required this.digitMax,
    required this.limitMode,
    required this.limitValue,
  });

  final String operation;
  final int digitMin;
  final int digitMax;
  final String limitMode;
  final int limitValue;

  SpeedConfig copyWith({
    String? operation,
    int? digitMin,
    int? digitMax,
    String? limitMode,
    int? limitValue,
  }) {
    return SpeedConfig(
      operation: operation ?? this.operation,
      digitMin: digitMin ?? this.digitMin,
      digitMax: digitMax ?? this.digitMax,
      limitMode: limitMode ?? this.limitMode,
      limitValue: limitValue ?? this.limitValue,
    );
  }

  String limitLabel({String language = 'zh'}) {
    final zh = language != 'en';
    if (limitMode == 'count') {
      return zh
          ? '$limitValue 题'
          : (limitValue == 1 ? '1 problem' : '$limitValue problems');
    }
    if (limitValue % 60 == 0) {
      final minutes = limitValue ~/ 60;
      if (zh) return '$minutes 分钟';
      return minutes == 1 ? '1 minute' : '$minutes minutes';
    }
    return zh ? '$limitValue 秒' : '$limitValue seconds';
  }

  String summary({String language = 'zh'}) =>
      '${limitLabel(language: language)} · ${operationLabel(operation, language: language)}';

  Map<String, Object> toJson() => {
    'operation': operation,
    'digitMin': digitMin,
    'digitMax': digitMax,
    'limitMode': limitMode,
    'limitValue': limitValue,
  };

  factory SpeedConfig.fromJson(Map<String, dynamic> json) {
    return SpeedConfig(
      operation: json['operation'] as String? ?? 'addition',
      digitMin: json['digitMin'] as int? ?? 1,
      digitMax: json['digitMax'] as int? ?? 1,
      limitMode: json['limitMode'] as String? ?? 'count',
      limitValue: json['limitValue'] as int? ?? 20,
    );
  }
}

SpeedConfig speedDefault(String grade) {
  switch (canonicalGrade(grade)) {
    case 'K':
      return const SpeedConfig(
        operation: 'mixed',
        digitMin: 1,
        digitMax: 1,
        limitMode: 'count',
        limitValue: 20,
      );
    case '2':
      return const SpeedConfig(
        operation: 'mixed',
        digitMin: 2,
        digitMax: 2,
        limitMode: 'count',
        limitValue: 20,
      );
    case '3':
      return const SpeedConfig(
        operation: 'mixed',
        digitMin: 1,
        digitMax: 1,
        limitMode: 'count',
        limitValue: 20,
      );
    case '4':
      return const SpeedConfig(
        operation: 'mixed',
        digitMin: 2,
        digitMax: 2,
        limitMode: 'count',
        limitValue: 20,
      );
    case '5':
      return const SpeedConfig(
        operation: 'mixed',
        digitMin: 1,
        digitMax: 1,
        limitMode: 'count',
        limitValue: 20,
      );
    default:
      return const SpeedConfig(
        operation: 'mixed',
        digitMin: 1,
        digitMax: 2,
        limitMode: 'count',
        limitValue: 20,
      );
  }
}

class FactDrill {
  const FactDrill({
    required this.title,
    required this.sample,
    required this.config,
  });

  final String title;
  final String sample;
  final SpeedConfig config;
}

SpeedConfig dailyPractice(String grade) {
  return speedDefault(grade).copyWith(limitMode: 'count', limitValue: 20);
}

/// Difficulty carried from one finished daily or speed round to the next.
class PracticeLevel {
  const PracticeLevel({
    this.level = 0,
    this.perfectStreak = 0,
    this.lowStreak = 0,
  });

  final int level;
  final int perfectStreak;
  final int lowStreak;

  /// Three perfect rounds raise the next round by one. Two rounds under
  /// 50% lower it. Anything in between breaks both streaks.
  PracticeLevel afterRound({required int correct, required int answered}) {
    if (answered <= 0) return this;
    final perfect = correct >= answered;
    final low = correct * 2 < answered;
    var nextPerfect = perfect ? perfectStreak + 1 : 0;
    var nextLow = low ? lowStreak + 1 : 0;
    var nextLevel = level;
    if (nextPerfect >= 3) {
      nextLevel = min(3, nextLevel + 1);
      nextPerfect = 0;
    } else if (nextLow >= 2) {
      nextLevel = max(0, nextLevel - 1);
      nextLow = 0;
    }
    return PracticeLevel(
      level: nextLevel,
      perfectStreak: nextPerfect,
      lowStreak: nextLow,
    );
  }

  Map<String, Object> toJson() => {
    'level': level,
    'perfectStreak': perfectStreak,
    'lowStreak': lowStreak,
  };

  factory PracticeLevel.fromJson(Map<String, dynamic> json) {
    return PracticeLevel(
      level: (json['level'] as int? ?? 0).clamp(0, 3),
      perfectStreak: json['perfectStreak'] as int? ?? 0,
      lowStreak: json['lowStreak'] as int? ?? 0,
    );
  }
}

/// Daily practice and speed drill each keep their own level.
String? practiceLevelTrack(String recordType) {
  if (recordType == 'daily') return 'daily';
  if (recordType == 'speed' || recordType.isEmpty) return 'speed';
  return null;
}

bool isDailyPractice(SpeedConfig config, String grade) {
  final daily = dailyPractice(grade);
  return config.operation == daily.operation &&
      config.digitMin == daily.digitMin &&
      config.digitMax == daily.digitMax &&
      config.limitMode == daily.limitMode &&
      config.limitValue == daily.limitValue;
}

/// Finished rounds saved before a source was stored still match by config.
/// A speed round of 20 is not a daily round.
bool countsAsDailyRound(SpeedRound round, String grade) {
  if (round.source == 'daily') return true;
  if (round.source.isNotEmpty) return false;
  return isDailyPractice(
    SpeedConfig(
      operation: round.operation,
      digitMin: round.digitMin,
      digitMax: round.digitMax,
      limitMode: round.limitMode,
      limitValue: round.limitValue,
    ),
    grade,
  );
}

/// Today's daily-practice totals. [accuracyLabel] is `—` when nothing was answered.
class DailyPracticeTally {
  const DailyPracticeTally({
    this.answered = 0,
    this.correct = 0,
    this.durationMs = 0,
  });

  final int answered;
  final int correct;
  final int durationMs;

  String get accuracyLabel =>
      answered == 0 ? '—' : '${(correct * 100 / answered).round()}%';

  DailyPracticeTally add(DailyPracticeTally other) {
    return DailyPracticeTally(
      answered: answered + other.answered,
      correct: correct + other.correct,
      durationMs: durationMs + other.durationMs,
    );
  }
}

/// Finished daily rounds for [today], plus an optional open round.
///
/// A finished count-mode round has no answered field; [SpeedRound.limitValue]
/// is how many questions were asked. Other operations and other local days
/// are left out. The open numbers are added only by the caller, so a saved
/// round and a cleared snapshot are not both included.
DailyPracticeTally tallyDailyPractice({
  required Iterable<SpeedRound> rounds,
  required String grade,
  required String today,
  int openAnswered = 0,
  int openCorrect = 0,
  int openDurationMs = 0,
}) {
  var answered = openAnswered;
  var correct = openCorrect;
  var durationMs = openDurationMs;
  for (final round in rounds) {
    if (formatYmd(round.createdAt.toLocal()) != today) continue;
    if (round.limitMode != 'count') continue;
    if (!countsAsDailyRound(round, grade)) continue;
    answered += round.limitValue;
    correct += round.correctCount;
    durationMs += round.durationMs;
  }
  return DailyPracticeTally(
    answered: answered,
    correct: correct,
    durationMs: durationMs,
  );
}

/// Stars for one finished daily round of [asked] problems.
///
/// Every answer right is 3. At least 80% is 2. At least 60% is 1.
/// A short or weaker round is 0.
int dailyRoundStars({required int correct, required int asked}) {
  if (asked <= 0) return 0;
  final earned = correct < 0 ? 0 : (correct > asked ? asked : correct);
  if (earned == asked) return 3;
  if (earned * 100 >= asked * 80) return 2;
  if (earned * 100 >= asked * 60) return 1;
  return 0;
}

/// Best star rating among today's finished daily rounds.
int bestDailyStars({
  required Iterable<SpeedRound> rounds,
  required String grade,
  required String today,
}) {
  var best = 0;
  for (final round in rounds) {
    if (formatYmd(round.createdAt.toLocal()) != today) continue;
    if (round.limitMode != 'count') continue;
    if (!countsAsDailyRound(round, grade)) continue;
    final stars = dailyRoundStars(
      correct: round.correctCount,
      asked: round.limitValue,
    );
    if (stars > best) best = stars;
  }
  return best;
}

/// Today's unfinished daily speed round, or null when the snapshot is something else.
DailyPracticeTally? openDailyPractice(
  SessionSnapshot? snapshot,
  String grade,
  String today,
) {
  if (snapshot == null ||
      snapshot.module != 'speed' ||
      snapshot.localDate != today) {
    return null;
  }
  try {
    final decoded = jsonDecode(snapshot.payload);
    if (decoded is! Map) return null;
    final json = Map<String, dynamic>.from(decoded);
    if (json['done'] == true) return null;
    final rawConfig = json['config'];
    if (rawConfig is! Map) return null;
    final config = SpeedConfig.fromJson(Map<String, dynamic>.from(rawConfig));
    final type = json['recordType'] as String? ?? '';
    if (type.isNotEmpty && type != 'daily') return null;
    if (type != 'daily' && !isDailyPractice(config, grade)) return null;
    return DailyPracticeTally(
      answered: _jsonInt(json['answered']),
      correct: _jsonInt(json['correct']),
      durationMs: _jsonInt(json['elapsedMs']),
    );
  } catch (_) {
    return null;
  }
}

int _jsonInt(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return 0;
}

List<FactDrill> factDrills(String grade) {
  SpeedConfig drill(
    String operation, {
    int digits = 1,
    String mode = 'count',
    int limit = 10,
  }) {
    return SpeedConfig(
      operation: operation,
      digitMin: 1,
      digitMax: digits,
      limitMode: mode,
      limitValue: limit,
    );
  }

  switch (canonicalGrade(grade)) {
    case 'K':
      return [
        FactDrill(
          title: 'Adding within 10',
          sample: '4 + 3 = ?',
          config: drill('addition'),
        ),
        FactDrill(
          title: 'Subtracting within 10',
          sample: '10 − 6 = ?',
          config: drill('subtraction'),
        ),
      ];
    case '1':
      return [
        FactDrill(
          title: 'Adding within 20',
          sample: '9 + 6 = ?',
          config: drill('addition', digits: 2),
        ),
        FactDrill(
          title: 'Subtracting within 20',
          sample: '15 − 7 = ?',
          config: drill('subtraction', digits: 2),
        ),
      ];
    case '2':
      return [
        FactDrill(
          title: 'Adding within 100',
          sample: '27 + 16 = ?',
          config: drill('addition', digits: 2),
        ),
        FactDrill(
          title: 'Subtracting within 100',
          sample: '53 − 18 = ?',
          config: drill('subtraction', digits: 2),
        ),
      ];
    case '3':
      return [
        FactDrill(
          title: 'Multiplication facts',
          sample: '6 × 7 = ?',
          config: drill('multiplication'),
        ),
        FactDrill(
          title: 'Division facts',
          sample: '42 ÷ 6 = ?',
          config: drill('division'),
        ),
      ];
    case '4':
      return [
        FactDrill(
          title: 'Two-digit multiplication',
          sample: '26 × 4 = ?',
          config: drill('multiplication', digits: 2),
        ),
        FactDrill(
          title: 'Division',
          sample: '72 ÷ 8 = ?',
          config: drill('division', digits: 2),
        ),
      ];
    default:
      return [
        FactDrill(
          title: '10%, 5%, and 1%',
          sample: '10% of \$80 = ?',
          config: drill('percent'),
        ),
        FactDrill(
          title: 'Decimal tenths',
          sample: '1.4 + 2.5 = ?',
          config: drill('decimal'),
        ),
        FactDrill(
          title: 'Fraction tenths',
          sample: '1/2 + 1/5 = ?',
          config: drill('fraction'),
        ),
      ];
  }
}

int personalBest(Iterable<int> scores) {
  var best = 0;
  for (final score in scores) {
    if (score > best) best = score;
  }
  return best;
}

class WeeklyReport {
  const WeeklyReport({
    required this.days,
    required this.problems,
    required this.correct,
    required this.newMastered,
    required this.mostMissedStep,
    required this.missedStepCount,
    required this.correctPerMinute,
  });

  final int days;
  final int problems;
  final int correct;
  final int newMastered;
  final int? mostMissedStep;
  final int missedStepCount;
  final double? correctPerMinute;

  double get accuracy => problems == 0 ? 0 : correct / problems;
}

/// How long a training record or a mistake stays on this device.
const keptRecordDays = 30;

/// True when [time] is still inside the last [days], counting from [now].
bool withinRecentDays(
  DateTime time,
  DateTime now, [
  int days = keptRecordDays,
]) {
  final cutoff = now.toUtc().subtract(Duration(days: days));
  return !time.toUtc().isBefore(cutoff);
}

WeeklyReport buildWeeklyReport({
  required String today,
  required List<Attempt> attempts,
  required List<SpeedRound> rounds,
  required List<Mastery> mastery,
  int spanDays = 7,
}) {
  final start = addDays(today, 1 - spanDays);
  bool inside(DateTime created) {
    final day = formatYmd(created.toLocal());
    return day.compareTo(start) >= 0 && day.compareTo(today) <= 0;
  }

  final recentAttempts = attempts.where((item) => inside(item.createdAt));
  final recentRounds = rounds.where((item) => inside(item.createdAt));
  final days = <String>{};
  var problems = 0;
  var correct = 0;
  final misses = <int, int>{};
  for (final attempt in recentAttempts) {
    days.add(formatYmd(attempt.createdAt.toLocal()));
    problems += 1;
    if (attempt.correct) correct += 1;
    final step = attempt.failedStep;
    if (!attempt.correct && step != null) {
      misses[step] = (misses[step] ?? 0) + 1;
    }
  }
  for (final round in recentRounds) {
    days.add(formatYmd(round.createdAt.toLocal()));
  }
  int? topStep;
  var topCount = 0;
  for (final entry in misses.entries) {
    if (entry.value > topCount ||
        (entry.value == topCount && (topStep == null || entry.key < topStep))) {
      topStep = entry.key;
      topCount = entry.value;
    }
  }
  var newMastered = 0;
  for (final item in mastery) {
    final on = item.masteredOn;
    if (item.mastered &&
        on != null &&
        on.compareTo(start) >= 0 &&
        on.compareTo(today) <= 0) {
      newMastered += 1;
    }
  }
  var durationMs = 0;
  var speedCorrect = 0;
  for (final round in recentRounds) {
    if (round.durationMs <= 0) continue;
    durationMs += round.durationMs;
    speedCorrect += round.correctCount;
  }
  return WeeklyReport(
    days: days.length,
    problems: problems,
    correct: correct,
    newMastered: newMastered,
    mostMissedStep: topCount == 0 ? null : topStep,
    missedStepCount: topCount,
    correctPerMinute: durationMs == 0
        ? null
        : speedCorrect / (durationMs / 60000),
  );
}

String hashPin(String pin, String salt) =>
    sha256.convert(utf8.encode('$salt:$pin')).toString();

final _accountEmail = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

String? accountEmailError(String email) {
  if (!_accountEmail.hasMatch(email.trim().toLowerCase())) {
    return 'Enter an email address.';
  }
  return null;
}

String? newPasswordError(String password, String again) {
  if (password.length < 8) return 'Use at least 8 characters.';
  if (password != again) return 'Those passwords do not match.';
  return null;
}

/// Wrong-problem practice needs a signed-in parent. On Android it also needs
/// the Google Play subscription. Other platforms do not sell it here.
bool errorTrainingAllowed({
  required bool signedIn,
  required bool subscribed,
  required bool playBilling,
}) {
  if (!signedIn) return false;
  if (!playBilling) return true;
  return subscribed;
}

String newSalt([Random? random]) {
  final source = random ?? Random.secure();
  return List.generate(
    16,
    (_) => source.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
}

bool looksLikePin(String value) => RegExp(r'^\d{4}$').hasMatch(value);

class PinVerdict {
  const PinVerdict({
    required this.ok,
    required this.locked,
    required this.waitSeconds,
    required this.settings,
  });

  final bool ok;
  final bool locked;
  final int waitSeconds;
  final DeviceSettings settings;
}

PinVerdict checkPin(DeviceSettings settings, String pin, DateTime now) {
  final lockedUntil = settings.pinLockedUntil;
  if (lockedUntil != null && now.isBefore(lockedUntil)) {
    return PinVerdict(
      ok: false,
      locked: true,
      waitSeconds: lockedUntil.difference(now).inSeconds + 1,
      settings: settings,
    );
  }
  if (settings.parentPinHash == null || settings.pinSalt == null) {
    return PinVerdict(
      ok: false,
      locked: false,
      waitSeconds: 0,
      settings: settings,
    );
  }
  if (hashPin(pin, settings.pinSalt!) == settings.parentPinHash) {
    return PinVerdict(
      ok: true,
      locked: false,
      waitSeconds: 0,
      settings: settings.copyWith(pinFailCount: 0, clearLock: true),
    );
  }
  final fails = settings.pinFailCount + 1;
  if (fails >= 4) {
    return PinVerdict(
      ok: false,
      locked: true,
      waitSeconds: 60,
      settings: settings.copyWith(
        pinFailCount: 0,
        pinLockedUntil: now.add(const Duration(seconds: 60)),
      ),
    );
  }
  return PinVerdict(
    ok: false,
    locked: false,
    waitSeconds: 0,
    settings: settings.copyWith(pinFailCount: fails, clearLock: true),
  );
}

String newId([Random? random]) {
  final source = random ?? Random();
  final time = DateTime.now().microsecondsSinceEpoch;
  return '$time-${source.nextInt(1 << 32)}';
}

/// Soft cell-shaded kid faces (toddler → preteen).
const kidAvatarIds = [
  'sprout',
  'petal',
  'acorn',
  'daisy',
  'sunny',
  'maple',
  'river',
  'cedar',
  'wren',
  'noah',
  'piper',
  'leo',
];

/// Kawaii animal portraits offered alongside kid faces.
const animalAvatarIds = [
  'lion',
  'seal',
  'squirrel',
  'zebra',
  'owl',
  'whale',
  'giraffe',
  'peacock',
  'fox',
  'panda',
  'penguin',
  'bunny',
];

/// All selectable child profile pictures.
const learnerAvatarIds = [...kidAvatarIds, ...animalAvatarIds];

/// A photo saved on this device. The rest of the id is the file path.
const photoAvatarPrefix = 'photo:';

bool isPhotoAvatar(String? stored) {
  return stored != null &&
      stored.startsWith(photoAvatarPrefix) &&
      stored.length > photoAvatarPrefix.length;
}

String? photoAvatarPath(String? stored) {
  if (!isPhotoAvatar(stored)) return null;
  return stored!.substring(photoAvatarPrefix.length);
}

String photoAvatarId(String path) => '$photoAvatarPrefix$path';

String avatarIdFor(String? stored, String seed) {
  if (isPhotoAvatar(stored)) return stored!;
  if (stored != null && learnerAvatarIds.contains(stored)) return stored;
  final index = seed.hashCode.abs() % learnerAvatarIds.length;
  return learnerAvatarIds[index];
}

class Learner {
  const Learner({
    required this.id,
    required this.displayName,
    required this.grade,
    this.avatar = 'sunny',
    required this.isGuest,
    required this.streakCount,
    required this.lastPracticeDate,
    required this.streakSkipWeek,
    required this.streakSkipUsed,
    required this.favorites,
    required this.seenLessons,
    required this.streakNotice,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String displayName;
  final String grade;
  final String avatar;
  final bool isGuest;
  final int streakCount;
  final String? lastPracticeDate;
  final String? streakSkipWeek;
  final bool streakSkipUsed;
  final List<String> favorites;
  final Map<String, String> seenLessons;
  final String? streakNotice;
  final DateTime createdAt;
  final DateTime updatedAt;

  Learner copyWith({
    String? displayName,
    String? grade,
    String? avatar,
    bool? isGuest,
    int? streakCount,
    String? lastPracticeDate,
    bool clearLastDate = false,
    String? streakSkipWeek,
    bool clearSkip = false,
    bool? streakSkipUsed,
    List<String>? favorites,
    Map<String, String>? seenLessons,
    String? streakNotice,
    bool clearNotice = false,
    DateTime? updatedAt,
  }) {
    return Learner(
      id: id,
      displayName: displayName ?? this.displayName,
      grade: grade ?? this.grade,
      avatar: avatar ?? this.avatar,
      isGuest: isGuest ?? this.isGuest,
      streakCount: streakCount ?? this.streakCount,
      lastPracticeDate: clearLastDate
          ? null
          : (lastPracticeDate ?? this.lastPracticeDate),
      streakSkipWeek: clearSkip
          ? null
          : (streakSkipWeek ?? this.streakSkipWeek),
      streakSkipUsed: clearSkip
          ? false
          : (streakSkipUsed ?? this.streakSkipUsed),
      favorites: favorites ?? this.favorites,
      seenLessons: seenLessons ?? this.seenLessons,
      streakNotice: clearNotice ? null : (streakNotice ?? this.streakNotice),
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class DeviceSettings {
  const DeviceSettings({
    required this.parentPinHash,
    required this.pinSalt,
    required this.telemetryEnabled,
    required this.activeLearnerId,
    required this.extraLearnersUnlocked,
    required this.printUnlocked,
    required this.accountEmail,
    required this.accountPasswordHash,
    required this.accountSalt,
    required this.accountProvider,
    required this.accountSubject,
    required this.accountName,
    this.accountAvatarPath,
    required this.signedIn,
    required this.subscriptionActive,
    required this.themeMode,
    required this.textScale,
    required this.language,
    required this.soundEnabled,
    required this.readAloudEnabled,
    required this.bookWrongs,
    required this.photoCheckAgreed,
    required this.pinFailCount,
    required this.pinLockedUntil,
    required this.createdAt,
    required this.updatedAt,
  });

  final String? parentPinHash;
  final String? pinSalt;
  final bool telemetryEnabled;
  final String? activeLearnerId;
  final bool extraLearnersUnlocked;
  final bool printUnlocked;
  final String? accountEmail;
  final String? accountPasswordHash;
  final String? accountSalt;
  final String? accountProvider;
  final String? accountSubject;
  final String? accountName;

  /// A parent photo saved on this device. Null uses the plain avatar.
  final String? accountAvatarPath;
  final bool signedIn;
  final bool subscriptionActive;
  final String themeMode;
  final String textScale;
  final String language;
  final bool soundEnabled;
  final bool readAloudEnabled;
  final bool bookWrongs;

  /// True after the parent has agreed once to send a homework photo to Gemini.
  final bool photoCheckAgreed;
  final int pinFailCount;
  final DateTime? pinLockedUntil;
  final DateTime createdAt;
  final DateTime updatedAt;

  double get textScaleFactor {
    switch (textScale) {
      case 'small':
        return 0.9;
      case 'large':
        return 1.15;
      default:
        return 1;
    }
  }

  factory DeviceSettings.fresh([DateTime? now]) {
    final time = now ?? DateTime.now().toUtc();
    return DeviceSettings(
      parentPinHash: null,
      pinSalt: null,
      telemetryEnabled: false,
      activeLearnerId: null,
      extraLearnersUnlocked: true,
      printUnlocked: true,
      accountEmail: null,
      accountPasswordHash: null,
      accountSalt: null,
      accountProvider: null,
      accountSubject: null,
      accountName: null,
      signedIn: false,
      subscriptionActive: false,
      themeMode: 'system',
      textScale: 'medium',
      language: 'zh',
      soundEnabled: true,
      readAloudEnabled: false,
      bookWrongs: true,
      photoCheckAgreed: false,
      pinFailCount: 0,
      pinLockedUntil: null,
      createdAt: time,
      updatedAt: time,
    );
  }

  DeviceSettings copyWith({
    String? parentPinHash,
    String? pinSalt,
    bool? telemetryEnabled,
    String? activeLearnerId,
    bool clearActive = false,
    bool? extraLearnersUnlocked,
    bool? printUnlocked,
    String? accountEmail,
    String? accountPasswordHash,
    String? accountSalt,
    String? accountProvider,
    String? accountSubject,
    String? accountName,
    String? accountAvatarPath,
    bool clearAvatar = false,
    bool clearAccountEmail = false,
    bool clearAccountName = false,
    bool clearPassword = false,
    bool? signedIn,
    bool? subscriptionActive,
    String? themeMode,
    String? textScale,
    String? language,
    bool? soundEnabled,
    bool? readAloudEnabled,
    bool? bookWrongs,
    bool? photoCheckAgreed,
    int? pinFailCount,
    DateTime? pinLockedUntil,
    bool clearLock = false,
    bool clearPin = false,
    DateTime? updatedAt,
  }) {
    return DeviceSettings(
      parentPinHash: clearPin ? null : (parentPinHash ?? this.parentPinHash),
      pinSalt: clearPin ? null : (pinSalt ?? this.pinSalt),
      telemetryEnabled: telemetryEnabled ?? this.telemetryEnabled,
      activeLearnerId: clearActive
          ? null
          : (activeLearnerId ?? this.activeLearnerId),
      extraLearnersUnlocked:
          extraLearnersUnlocked ?? this.extraLearnersUnlocked,
      printUnlocked: printUnlocked ?? this.printUnlocked,
      accountEmail: clearAccountEmail
          ? null
          : (accountEmail ?? this.accountEmail),
      accountPasswordHash: clearPassword
          ? null
          : (accountPasswordHash ?? this.accountPasswordHash),
      accountSalt: clearPassword ? null : (accountSalt ?? this.accountSalt),
      accountProvider: accountProvider ?? this.accountProvider,
      accountSubject: accountSubject ?? this.accountSubject,
      accountName: clearAccountName ? null : (accountName ?? this.accountName),
      accountAvatarPath: clearAvatar
          ? null
          : (accountAvatarPath ?? this.accountAvatarPath),
      signedIn: signedIn ?? this.signedIn,
      subscriptionActive: subscriptionActive ?? this.subscriptionActive,
      themeMode: themeMode ?? this.themeMode,
      textScale: textScale ?? this.textScale,
      language: language ?? this.language,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      readAloudEnabled: readAloudEnabled ?? this.readAloudEnabled,
      bookWrongs: bookWrongs ?? this.bookWrongs,
      photoCheckAgreed: photoCheckAgreed ?? this.photoCheckAgreed,
      pinFailCount: pinFailCount ?? this.pinFailCount,
      pinLockedUntil: clearLock
          ? null
          : (pinLockedUntil ?? this.pinLockedUntil),
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

/// How many children this sign-in may keep.
///
/// A guest keeps one. Google and Apple each keep three. The Me page
/// watches the result through `appProvider`, the Riverpod handle for
/// [AppController].
int learnerCapFor(DeviceSettings settings) {
  switch (settings.accountProvider) {
    case 'guest':
      return 1;
    case 'google':
    case 'apple':
      return 3;
    default:
      return settings.extraLearnersUnlocked ? 24 : 1;
  }
}

class Attempt {
  const Attempt({
    required this.id,
    required this.learnerId,
    required this.trickId,
    required this.prompt,
    required this.userAnswer,
    required this.correctAnswer,
    required this.correct,
    required this.failedStep,
    required this.mode,
    required this.createdAt,
  });

  final String id;
  final String learnerId;
  final String trickId;
  final String prompt;
  final String userAnswer;
  final String correctAnswer;
  final bool correct;
  final int? failedStep;
  final String mode;
  final DateTime createdAt;
}

class WrongItem {
  const WrongItem({
    required this.id,
    required this.learnerId,
    required this.attemptId,
    required this.trickId,
    required this.prompt,
    required this.userAnswer,
    required this.correctAnswer,
    required this.failedStep,
    required this.stepsJson,
    required this.reviewedOk,
    required this.createdAt,
    required this.updatedAt,
    this.practiceType = '',
    this.practiceId = '',
  });

  final String id;
  final String learnerId;
  final String attemptId;
  final String trickId;
  final String prompt;
  final String userAnswer;
  final String correctAnswer;
  final int? failedStep;
  final String stepsJson;
  final bool reviewedOk;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Training-record type, such as `daily` or `trick:add-10`. Empty on older rows.
  final String practiceType;

  /// Id of the finished practice this mistake came from, when one was saved.
  final String practiceId;

  WrongItem copyWith({
    bool? reviewedOk,
    DateTime? updatedAt,
    String? practiceType,
    String? practiceId,
  }) {
    return WrongItem(
      id: id,
      learnerId: learnerId,
      attemptId: attemptId,
      trickId: trickId,
      prompt: prompt,
      userAnswer: userAnswer,
      correctAnswer: correctAnswer,
      failedStep: failedStep,
      stepsJson: stepsJson,
      reviewedOk: reviewedOk ?? this.reviewedOk,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      practiceType: practiceType ?? this.practiceType,
      practiceId: practiceId ?? this.practiceId,
    );
  }
}

class SpeedRound {
  const SpeedRound({
    required this.id,
    required this.learnerId,
    required this.operation,
    required this.digitMin,
    required this.digitMax,
    required this.limitMode,
    required this.limitValue,
    required this.correctCount,
    required this.durationMs,
    required this.createdAt,
    this.source = '',
  });

  final String id;
  final String learnerId;
  final String operation;
  final int digitMin;
  final int digitMax;
  final String limitMode;
  final int limitValue;
  final int correctCount;
  final int durationMs;
  final DateTime createdAt;

  /// `daily`, `speed`, or empty on rounds saved before this field existed.
  final String source;
}

class Mastery {
  const Mastery({
    required this.learnerId,
    required this.trickId,
    required this.rate,
    required this.mastered,
    required this.masteredAt,
    required this.masteredOn,
    required this.consecutive,
    required this.review3Done,
    required this.review14Done,
    required this.createdAt,
    required this.updatedAt,
  });

  final String learnerId;
  final String trickId;
  final double rate;
  final bool mastered;
  final DateTime? masteredAt;
  final String? masteredOn;
  final int consecutive;
  final bool review3Done;
  final bool review14Done;
  final DateTime createdAt;
  final DateTime updatedAt;

  String get key => '$learnerId:$trickId';
}

class Assignment {
  const Assignment({
    required this.id,
    required this.learnerId,
    required this.localDate,
    required this.kind,
    required this.trickId,
    required this.speedConfig,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String learnerId;
  final String localDate;
  final String kind;
  final String? trickId;
  final String? speedConfig;
  final String status;
  final DateTime createdAt;
  final DateTime updatedAt;

  SpeedConfig? get parsedSpeed {
    if (speedConfig == null || speedConfig!.isEmpty) return null;
    return SpeedConfig.fromJson(
      jsonDecode(speedConfig!) as Map<String, dynamic>,
    );
  }
}

class Certificate {
  const Certificate({
    required this.id,
    required this.learnerId,
    required this.kind,
    required this.trickId,
    required this.speedRoundId,
    required this.title,
    required this.issuedAt,
  });

  final String id;
  final String learnerId;
  final String kind;
  final String? trickId;
  final String? speedRoundId;
  final String title;
  final DateTime issuedAt;
}

class SessionSnapshot {
  const SessionSnapshot({
    required this.learnerId,
    required this.module,
    required this.trickId,
    required this.localDate,
    required this.payload,
    required this.updatedAt,
  });

  final String learnerId;
  final String module;
  final String? trickId;
  final String localDate;
  final String payload;
  final DateTime updatedAt;
}
