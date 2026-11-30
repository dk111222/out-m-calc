import 'dart:math';

import 'core.dart';
import 'training_record.dart';

/// Seven days, or thirty days, ending on the selected period.
class ReportWindow {
  const ReportWindow({
    required this.start,
    required this.end,
    required this.days,
  });

  final String start;
  final String end;
  final List<String> days;

  bool contains(String ymd) =>
      ymd.compareTo(start) >= 0 && ymd.compareTo(end) <= 0;
}

/// [shift] 0 ends today. 1 is the period just before that.
/// A week is 7 days. A month is 30 days.
ReportWindow reportWindow({
  required String today,
  required bool month,
  int shift = 0,
}) {
  final length = month ? 30 : 7;
  final end = addDays(today, -length * shift);
  final start = addDays(end, 1 - length);
  return ReportWindow(
    start: start,
    end: end,
    days: [for (var i = 0; i < length; i++) addDays(start, i)],
  );
}

enum SkillLevel { mastered, developing, needsPractice }

enum ReportTone { accuracyUp, moreProblems, strong, showedUp, focus, quiet }

class ClassifiedPrompt {
  const ClassifiedPrompt({
    required this.operation,
    required this.fact,
    required this.pattern,
    required this.level,
  });

  final String operation;
  final String fact;
  final String pattern;
  final String level;
}

/// Turns a practice prompt into an operation, a fact, and a difficulty.
ClassifiedPrompt? classifyPrompt(String prompt) {
  final text = prompt.replaceAll('=', ' ').replaceAll('?', ' ').trim();
  if (text.contains('%')) {
    return const ClassifiedPrompt(
      operation: 'percent',
      fact: 'percent',
      pattern: 'percent',
      level: 'challenge',
    );
  }
  final fractions = RegExp(r'\d+\s*/\s*\d+').allMatches(text).length;
  if (fractions >= 2 || (fractions == 1 && RegExp(r'[+−–-]').hasMatch(text))) {
    return const ClassifiedPrompt(
      operation: 'fraction',
      fact: 'fraction',
      pattern: 'fraction',
      level: 'challenge',
    );
  }
  if (text.contains('.')) {
    return const ClassifiedPrompt(
      operation: 'decimal',
      fact: 'decimal',
      pattern: 'decimal',
      level: 'challenge',
    );
  }
  final match = RegExp(r'(\d+)\s*([+−–\-*×xX÷/])\s*(\d+)').firstMatch(text);
  if (match == null) return null;
  final left = int.parse(match.group(1)!);
  final sign = match.group(2)!;
  final right = int.parse(match.group(3)!);
  final operation = switch (sign) {
    '×' || 'x' || 'X' || '*' => 'multiplication',
    '÷' || '/' => 'division',
    '−' || '–' || '-' => 'subtraction',
    _ => 'addition',
  };
  final fact = _factKey(operation, left, right);
  final carrying =
      operation == 'addition' &&
      left % 10 + right % 10 >= 10 &&
      (left >= 10 || right >= 10);
  final borrowing = operation == 'subtraction' && left % 10 < right % 10;
  final cap = max(left, right);
  final level = cap >= 100
      ? 'challenge'
      : cap >= 10
      ? 'intermediate'
      : 'basic';
  return ClassifiedPrompt(
    operation: operation,
    fact: fact,
    pattern: carrying
        ? 'carrying'
        : borrowing
        ? 'borrowing'
        : fact,
    level: level,
  );
}

String _factKey(String operation, int left, int right) {
  final cap = max(left, right);
  switch (operation) {
    case 'addition':
      if (cap <= 10 && left + right <= 10) return 'sums-10';
      if (cap <= 20 && left + right <= 20) return 'sums-20';
      if (cap < 100) return 'sums-100';
      return 'sums-wide';
    case 'subtraction':
      if (left <= 10) return 'diff-10';
      if (left <= 20) return 'diff-20';
      if (left < 100) return 'diff-100';
      return 'diff-wide';
    case 'multiplication':
      if (left <= 10 && right <= 10) return 'times-facts';
      return 'times-wide';
    case 'division':
      if (left <= 100 && right <= 10) return 'divide-facts';
      return 'divide-wide';
    default:
      return operation;
  }
}

SkillLevel skillLevel(int correct, int asked) {
  if (asked <= 0) return SkillLevel.needsPractice;
  final rate = correct / asked;
  if (asked >= 8 && rate >= 0.9) return SkillLevel.mastered;
  if (rate >= 0.7) return SkillLevel.developing;
  return SkillLevel.needsPractice;
}

class SkillStat {
  const SkillStat({
    required this.key,
    required this.asked,
    required this.correct,
    required this.durationMs,
    required this.timed,
  });

  final String key;
  final int asked;
  final int correct;
  final int durationMs;
  final int timed;

  int get accuracy {
    if (asked <= 0) return 0;
    return ((correct * 100) / asked).round();
  }

  int? get averageMs => timed <= 0 ? null : durationMs ~/ timed;

  SkillLevel get level => skillLevel(correct, asked);
}

class DayPoint {
  const DayPoint({
    required this.date,
    required this.problems,
    required this.correct,
    required this.durationMs,
  });

  final String date;
  final int problems;
  final int correct;
  final int durationMs;

  int? get accuracy =>
      problems <= 0 ? null : ((correct * 100) / problems).round();

  int? get averageMs =>
      problems <= 0 || durationMs <= 0 ? null : durationMs ~/ problems;
}

class RepeatMiss {
  const RepeatMiss({required this.prompt, required this.count});

  final String prompt;
  final int count;
}

class ReportSession {
  const ReportSession({required this.practice});

  final TrainingPractice practice;
}

class LearningReport {
  const LearningReport({
    required this.window,
    required this.sessions,
    required this.problems,
    required this.correct,
    required this.previousSessions,
    required this.previousProblems,
    required this.previousCorrect,
    required this.days,
    required this.operations,
    required this.facts,
    required this.levels,
    required this.wrongCount,
    required this.topWrongs,
    required this.repeats,
    required this.averageResponseMs,
    required this.fastestRoundMs,
    required this.averageSessionMs,
    required this.previousAverageResponseMs,
    required this.badges,
    required this.milestones,
    required this.tone,
    required this.toneValue,
    required this.focusKey,
    required this.practices,
    required this.lastPracticeAt,
    required this.lastAccuracy,
  });

  final ReportWindow window;
  final int sessions;
  final int problems;
  final int correct;
  final int previousSessions;
  final int previousProblems;
  final int previousCorrect;
  final List<DayPoint> days;
  final List<SkillStat> operations;
  final List<SkillStat> facts;
  final List<SkillStat> levels;
  final int wrongCount;
  final List<SkillStat> topWrongs;
  final List<RepeatMiss> repeats;
  final int? averageResponseMs;
  final int? fastestRoundMs;
  final int? averageSessionMs;
  final int? previousAverageResponseMs;
  final List<String> badges;
  final List<({String kind, int value})> milestones;
  final ReportTone tone;
  final int toneValue;
  final String? focusKey;
  final List<TrainingPractice> practices;
  final DateTime? lastPracticeAt;
  final int? lastAccuracy;

  int get accuracy {
    if (problems <= 0) return 0;
    return ((correct * 100) / problems).round();
  }

  int? get sessionChange => _relative(sessions, previousSessions);

  int? get problemChange => _relative(problems, previousProblems);

  int? get accuracyChange {
    if (problems <= 0 || previousProblems <= 0) return null;
    final then = ((previousCorrect * 100) / previousProblems).round();
    return accuracy - then;
  }

  bool get quiet => problems == 0 && sessions == 0;
}

int? _relative(int current, int previous) {
  if (previous <= 0) return null;
  return (((current - previous) * 100) / previous).round();
}

class _Bucket {
  int asked = 0;
  int correct = 0;
  int durationMs = 0;
  int timed = 0;

  void add(bool right, int paceMs) {
    asked += 1;
    if (right) correct += 1;
    if (paceMs > 0) {
      durationMs += paceMs;
      timed += 1;
    }
  }

  SkillStat stat(String key) => SkillStat(
    key: key,
    asked: asked,
    correct: correct,
    durationMs: durationMs,
    timed: timed,
  );
}

class _DayBucket {
  int problems = 0;
  int correct = 0;
  int durationMs = 0;
}

/// Builds one child's report from finished practices. Counts come from the
/// saved rounds. Per-question time is the round's average, because a single
/// answer is not timed.
LearningReport buildLearningReport({
  required String today,
  required bool month,
  int shift = 0,
  required List<TrainingPractice> practices,
  int streak = 0,
}) {
  final window = reportWindow(today: today, month: month, shift: shift);
  final before = reportWindow(today: today, month: month, shift: shift + 1);
  final current = <TrainingPractice>[];
  final prior = <TrainingPractice>[];
  TrainingPractice? latestOutside;
  for (final practice in practices) {
    final day = formatYmd(practice.finishedAt.toLocal());
    if (window.contains(day)) {
      current.add(practice);
    } else if (before.contains(day)) {
      prior.add(practice);
    }
    if (!window.contains(day)) {
      final latest = latestOutside;
      if (latest == null || practice.finishedAt.isAfter(latest.finishedAt)) {
        latestOutside = practice;
      }
    }
  }
  current.sort((a, b) => b.finishedAt.compareTo(a.finishedAt));

  final totals = _totals(current);
  final priorTotals = _totals(prior);
  final byDay = <String, _DayBucket>{};
  for (final practice in current) {
    final day = formatYmd(practice.finishedAt.toLocal());
    final bucket = byDay.putIfAbsent(day, _DayBucket.new);
    bucket.problems += practice.questionCount;
    bucket.correct += practice.correctCount;
    bucket.durationMs += practice.durationMs;
  }
  final days = [
    for (final day in window.days)
      DayPoint(
        date: day,
        problems: byDay[day]?.problems ?? 0,
        correct: byDay[day]?.correct ?? 0,
        durationMs: byDay[day]?.durationMs ?? 0,
      ),
  ];

  final operations = <String, _Bucket>{};
  final facts = <String, _Bucket>{};
  final levels = <String, _Bucket>{
    'basic': _Bucket(),
    'intermediate': _Bucket(),
    'challenge': _Bucket(),
  };
  final wrongs = <String, _Bucket>{};
  final repeat = <String, int>{};
  var wrongCount = 0;
  for (final practice in current) {
    final pace = practice.questionCount <= 0 || practice.durationMs <= 0
        ? 0
        : practice.durationMs ~/ practice.questionCount;
    if (practice.questionItems.isEmpty) {
      wrongCount += max(0, practice.questionCount - practice.correctCount);
      continue;
    }
    for (final item in practice.questionItems) {
      final kind = classifyPrompt(item.question);
      if (!item.isCorrect) {
        wrongCount += 1;
        repeat[item.question] = (repeat[item.question] ?? 0) + 1;
      }
      if (kind == null) continue;
      operations
          .putIfAbsent(kind.operation, _Bucket.new)
          .add(item.isCorrect, pace);
      facts.putIfAbsent(kind.fact, _Bucket.new).add(item.isCorrect, pace);
      levels[kind.level]!.add(item.isCorrect, pace);
      if (!item.isCorrect) {
        wrongs.putIfAbsent(kind.pattern, _Bucket.new).add(false, 0);
      }
    }
  }

  const operationOrder = [
    'addition',
    'subtraction',
    'multiplication',
    'division',
    'percent',
    'decimal',
    'fraction',
  ];
  final operationStats = [
    for (final key in operationOrder)
      if (operations[key] != null) operations[key]!.stat(key),
  ];
  final factStats = facts.entries.map((e) => e.value.stat(e.key)).toList()
    ..sort((a, b) {
      final level = b.level.index.compareTo(a.level.index);
      if (level != 0) return level;
      return a.accuracy.compareTo(b.accuracy);
    });
  final levelStats = [
    for (final key in ['basic', 'intermediate', 'challenge'])
      levels[key]!.stat(key),
  ];
  final topWrongs = wrongs.entries.map((e) => e.value.stat(e.key)).toList()
    ..sort((a, b) => b.asked.compareTo(a.asked));
  final repeats =
      repeat.entries
          .where((entry) => entry.value >= 2)
          .map((entry) => RepeatMiss(prompt: entry.key, count: entry.value))
          .toList()
        ..sort((a, b) => b.count.compareTo(a.count));

  var fastest = 0;
  for (final practice in current) {
    if (practice.questionCount <= 0 || practice.durationMs <= 0) continue;
    final pace = practice.durationMs ~/ practice.questionCount;
    if (pace <= 0) continue;
    if (fastest == 0 || pace < fastest) fastest = pace;
  }

  final earlier = latestOutside;
  final focus = _focus(factStats);
  final narrative = _narrative(
    sessions: totals.$1,
    problems: totals.$2,
    correct: totals.$3,
    previousProblems: priorTotals.$2,
    previousCorrect: priorTotals.$3,
    focus: focus,
  );
  final askedBefore = practices
      .where(
        (practice) =>
            formatYmd(practice.finishedAt.toLocal()).compareTo(window.start) <
            0,
      )
      .fold<int>(0, (sum, practice) => sum + practice.questionCount);

  return LearningReport(
    window: window,
    sessions: totals.$1,
    problems: totals.$2,
    correct: totals.$3,
    previousSessions: priorTotals.$1,
    previousProblems: priorTotals.$2,
    previousCorrect: priorTotals.$3,
    days: days,
    operations: operationStats,
    facts: factStats,
    levels: levelStats.where((stat) => stat.asked > 0).toList(),
    wrongCount: wrongCount,
    topWrongs: topWrongs.take(3).toList(),
    repeats: repeats.take(3).toList(),
    averageResponseMs: totals.$2 <= 0 || totals.$4 <= 0
        ? null
        : totals.$4 ~/ totals.$2,
    fastestRoundMs: fastest == 0 ? null : fastest,
    averageSessionMs: totals.$1 <= 0 || totals.$4 <= 0
        ? null
        : totals.$4 ~/ totals.$1,
    previousAverageResponseMs: priorTotals.$2 <= 0 || priorTotals.$4 <= 0
        ? null
        : priorTotals.$4 ~/ priorTotals.$2,
    badges: _badges(
      current: current,
      month: month,
      days: days,
      previousPace: priorTotals.$2 <= 0 || priorTotals.$4 <= 0
          ? null
          : priorTotals.$4 ~/ priorTotals.$2,
    ),
    milestones: _milestones(
      streak: streak,
      askedBefore: askedBefore,
      askedNow: totals.$2,
      practiced: totals.$1 > 0,
    ),
    tone: narrative.$1,
    toneValue: narrative.$2,
    focusKey: focus,
    practices: current,
    lastPracticeAt: earlier?.finishedAt,
    lastAccuracy: earlier == null || earlier.questionCount <= 0
        ? null
        : ((earlier.correctCount * 100) / earlier.questionCount).round(),
  );
}

(int, int, int, int) _totals(List<TrainingPractice> practices) {
  var sessions = 0;
  var problems = 0;
  var correct = 0;
  var duration = 0;
  for (final practice in practices) {
    sessions += 1;
    problems += practice.questionCount;
    correct += practice.correctCount;
    duration += practice.durationMs;
  }
  return (sessions, problems, correct, duration);
}

String? _focus(List<SkillStat> facts) {
  SkillStat? weakest;
  for (final stat in facts) {
    if (stat.asked < 3) continue;
    if (stat.level == SkillLevel.mastered || stat.accuracy >= 90) continue;
    if (weakest == null ||
        stat.accuracy < weakest.accuracy ||
        (stat.accuracy == weakest.accuracy &&
            stat.level.index > weakest.level.index)) {
      weakest = stat;
    }
  }
  return weakest?.key;
}

(ReportTone, int) _narrative({
  required int sessions,
  required int problems,
  required int correct,
  required int previousProblems,
  required int previousCorrect,
  required String? focus,
}) {
  if (problems <= 0 && sessions <= 0) return (ReportTone.quiet, 0);
  if (problems > 0 && previousProblems > 0) {
    final now = ((correct * 100) / problems).round();
    final then = ((previousCorrect * 100) / previousProblems).round();
    final points = now - then;
    if (points >= 3) return (ReportTone.accuracyUp, points);
  }
  if (problems >= 10 && correct * 10 >= problems * 9) {
    return (ReportTone.strong, ((correct * 100) / problems).round());
  }
  if (previousProblems > 0 && problems > previousProblems) {
    return (ReportTone.moreProblems, problems - previousProblems);
  }
  if (focus != null) return (ReportTone.focus, 0);
  return (ReportTone.showedUp, sessions);
}

List<String> _badges({
  required List<TrainingPractice> current,
  required bool month,
  required List<DayPoint> days,
  required int? previousPace,
}) {
  final badges = <String>[];
  final perfect = current.any(
    (practice) =>
        practice.questionCount >= 5 &&
        practice.correctCount == practice.questionCount,
  );
  if (perfect) badges.add('perfect');
  final practicedDays = days.where((day) => day.problems > 0).length;
  final consistent = month ? practicedDays >= 10 : practicedDays >= 4;
  if (consistent) badges.add('consistent');
  final fast = current.any((practice) {
    if (practice.questionCount < 5 || practice.durationMs <= 0) return false;
    if (practice.correctCount * 10 < practice.questionCount * 8) return false;
    final pace = practice.durationMs ~/ practice.questionCount;
    if (previousPace != null) return pace < previousPace;
    return pace <= 4000;
  });
  if (fast) badges.add('speed');
  return badges;
}

List<({String kind, int value})> _milestones({
  required int streak,
  required int askedBefore,
  required int askedNow,
  required bool practiced,
}) {
  final marks = <({String kind, int value})>[];
  if (practiced) {
    const steps = [50, 100, 250, 500];
    final after = askedBefore + askedNow;
    for (final step in steps) {
      if (askedBefore < step && after >= step) {
        marks.add((kind: 'problems', value: step));
      }
    }
  }
  if (practiced && streak > 0) {
    const steps = [3, 7, 14, 30];
    var reached = 0;
    for (final step in steps) {
      if (streak >= step) reached = step;
    }
    if (reached > 0) marks.add((kind: 'streak', value: reached));
  }
  return marks;
}

/// The speed round that matches a weak fact for this grade.
SpeedConfig configForFocus(String grade, String focusKey) {
  final operation = switch (focusKey) {
    'carrying' ||
    'sums-10' ||
    'sums-20' ||
    'sums-100' ||
    'sums-wide' => 'addition',
    'borrowing' ||
    'diff-10' ||
    'diff-20' ||
    'diff-100' ||
    'diff-wide' => 'subtraction',
    'times-facts' || 'times-wide' => 'multiplication',
    'divide-facts' || 'divide-wide' => 'division',
    'percent' => 'percent',
    'decimal' => 'decimal',
    'fraction' => 'fraction',
    _ => 'mixed',
  };
  for (final drill in factDrills(grade)) {
    if (drill.config.operation == operation) return drill.config;
  }
  return speedForLevel(
    speedDefault(grade).copyWith(operation: operation),
    grade,
  );
}
