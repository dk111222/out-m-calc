import 'dart:math';

import 'core.dart';
import 'digit_drill.dart';
import 'engine.dart';
import 'training_record.dart';

class RoundMiss {
  const RoundMiss({
    required this.trickId,
    required this.prompt,
    required this.userAnswer,
    required this.correctAnswer,
    required this.steps,
    this.failedStep,
  });

  final String trickId;
  final String prompt;
  final String userAnswer;
  final String correctAnswer;
  final int? failedStep;
  final List<StepAsk> steps;

  Map<String, Object?> toJson() => {
    'trickId': trickId,
    'prompt': prompt,
    'userAnswer': userAnswer,
    'correctAnswer': correctAnswer,
    'failedStep': failedStep,
    'steps': steps.map((step) => step.toJson()).toList(),
  };

  factory RoundMiss.fromJson(Map<String, dynamic> json) {
    return RoundMiss(
      trickId: json['trickId'] as String? ?? '',
      prompt: json['prompt'] as String? ?? '',
      userAnswer: json['userAnswer'] as String? ?? '',
      correctAnswer: json['correctAnswer'] as String? ?? '',
      failedStep: json['failedStep'] as int?,
      steps: (json['steps'] as List? ?? const [])
          .map((item) => StepAsk.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }
}

class PracticeView {
  const PracticeView({
    required this.learnerId,
    required this.trickId,
    required this.items,
    required this.index,
    required this.stepIndex,
    required this.draft,
    required this.phase,
    required this.locked,
    required this.mark,
    required this.correctCount,
    required this.failedStep,
    required this.dirtyMiss,
    required this.firstWrongInput,
    required this.shownWrongFinal,
    required this.pending,
    required this.missedNotes,
    required this.repairWrongId,
    required this.active,
    this.previousPrompt,
    this.previousAnswer,
    this.previousCorrect,
    this.misses = const [],
    this.elapsedMs = 0,
    this.answers = const [],
    this.recordType = '',
    this.logId = '',
  });

  final String learnerId;
  final String trickId;
  final List<Problem> items;
  final int index;
  final int stepIndex;
  final String draft;
  final String phase;
  final bool locked;
  final String? mark;
  final int correctCount;
  final int? failedStep;
  final bool dirtyMiss;
  final String? firstWrongInput;
  final String? shownWrongFinal;
  final String? pending;
  final List<String> missedNotes;
  final String? repairWrongId;
  final bool active;
  final String? previousPrompt;
  final String? previousAnswer;
  final bool? previousCorrect;
  final List<RoundMiss> misses;
  final int elapsedMs;
  final List<TrainingQuestion> answers;

  /// How this round should appear in the practice log: trick, repair, or scan.
  final String recordType;

  /// Stable id for this round's practice-log row, including a partial one.
  final String logId;

  Problem? get current =>
      index >= 0 && index < items.length ? items[index] : null;

  bool get showingSteps =>
      phase == 'guided' || phase == 'locate' || phase == 'review';

  factory PracticeView.start({
    required String learnerId,
    required String trickId,
    required List<Problem> items,
    String? repairWrongId,
    String recordType = '',
  }) {
    final first = items.first;
    final phase = first.review ? 'review' : (first.guided ? 'guided' : 'final');
    return PracticeView(
      learnerId: learnerId,
      trickId: trickId,
      items: items,
      index: 0,
      stepIndex: 0,
      draft: '',
      phase: phase,
      locked: false,
      mark: null,
      correctCount: 0,
      failedStep: null,
      dirtyMiss: false,
      firstWrongInput: null,
      shownWrongFinal: null,
      pending: null,
      missedNotes: const [],
      repairWrongId: repairWrongId,
      active: true,
      recordType: recordType,
      logId: newId(),
    );
  }

  PracticeView copy({
    int? index,
    int? stepIndex,
    String? draft,
    String? phase,
    bool? locked,
    String? mark,
    bool clearMark = false,
    int? correctCount,
    int? failedStep,
    bool clearFailed = false,
    bool? dirtyMiss,
    String? firstWrongInput,
    bool clearFirst = false,
    String? shownWrongFinal,
    bool clearShown = false,
    String? pending,
    bool clearPending = false,
    List<String>? missedNotes,
    bool? active,
    String? previousPrompt,
    String? previousAnswer,
    bool? previousCorrect,
    List<RoundMiss>? misses,
    int? elapsedMs,
    List<TrainingQuestion>? answers,
    String? logId,
  }) {
    return PracticeView(
      learnerId: learnerId,
      trickId: trickId,
      items: items,
      index: index ?? this.index,
      stepIndex: stepIndex ?? this.stepIndex,
      draft: draft ?? this.draft,
      phase: phase ?? this.phase,
      locked: locked ?? this.locked,
      mark: clearMark ? null : (mark ?? this.mark),
      correctCount: correctCount ?? this.correctCount,
      failedStep: clearFailed ? null : (failedStep ?? this.failedStep),
      dirtyMiss: dirtyMiss ?? this.dirtyMiss,
      firstWrongInput: clearFirst
          ? null
          : (firstWrongInput ?? this.firstWrongInput),
      shownWrongFinal: clearShown
          ? null
          : (shownWrongFinal ?? this.shownWrongFinal),
      pending: clearPending ? null : (pending ?? this.pending),
      missedNotes: missedNotes ?? this.missedNotes,
      repairWrongId: repairWrongId,
      active: active ?? this.active,
      previousPrompt: previousPrompt ?? this.previousPrompt,
      previousAnswer: previousAnswer ?? this.previousAnswer,
      previousCorrect: previousCorrect ?? this.previousCorrect,
      misses: misses ?? this.misses,
      elapsedMs: elapsedMs ?? this.elapsedMs,
      answers: answers ?? this.answers,
      recordType: recordType,
      logId: logId ?? this.logId,
    );
  }

  Map<String, Object?> toJson() => {
    'learnerId': learnerId,
    'trickId': trickId,
    'items': items.map((item) => item.toJson()).toList(),
    'index': index,
    'stepIndex': stepIndex,
    'draft': draft,
    'phase': phase,
    'locked': locked,
    'mark': mark,
    'correctCount': correctCount,
    'failedStep': failedStep,
    'dirtyMiss': dirtyMiss,
    'firstWrongInput': firstWrongInput,
    'shownWrongFinal': shownWrongFinal,
    'pending': pending,
    'missedNotes': missedNotes,
    'repairWrongId': repairWrongId,
    'active': active,
    'previousPrompt': previousPrompt,
    'previousAnswer': previousAnswer,
    'previousCorrect': previousCorrect,
    'misses': misses.map((miss) => miss.toJson()).toList(),
    'elapsedMs': elapsedMs,
    'answers': answers.map((item) => item.toJson()).toList(),
    'recordType': recordType,
    'logId': logId,
  };

  factory PracticeView.fromJson(Map<String, dynamic> json) {
    return PracticeView(
      learnerId: json['learnerId'] as String,
      trickId: json['trickId'] as String,
      items: (json['items'] as List)
          .map((item) => Problem.fromJson(item as Map<String, dynamic>))
          .toList(),
      index: json['index'] as int,
      stepIndex: json['stepIndex'] as int,
      draft: json['draft'] as String? ?? '',
      phase: json['phase'] as String,
      locked: json['locked'] as bool? ?? false,
      mark: json['mark'] as String?,
      correctCount: json['correctCount'] as int? ?? 0,
      failedStep: json['failedStep'] as int?,
      dirtyMiss: json['dirtyMiss'] as bool? ?? false,
      firstWrongInput: json['firstWrongInput'] as String?,
      shownWrongFinal: json['shownWrongFinal'] as String?,
      pending: json['pending'] as String?,
      missedNotes: (json['missedNotes'] as List?)?.cast<String>() ?? const [],
      repairWrongId: json['repairWrongId'] as String?,
      active: json['active'] as bool? ?? true,
      previousPrompt: json['previousPrompt'] as String?,
      previousAnswer: json['previousAnswer'] as String?,
      previousCorrect: json['previousCorrect'] as bool?,
      misses: (json['misses'] as List? ?? const [])
          .map((item) => RoundMiss.fromJson(item as Map<String, dynamic>))
          .toList(),
      elapsedMs: json['elapsedMs'] as int? ?? 0,
      answers: TrainingQuestion.listFrom(json['answers']),
      recordType: json['recordType'] as String? ?? '',
      logId: _keptLogId(json['logId']),
    );
  }
}

class AttemptDraft {
  const AttemptDraft({
    required this.trickId,
    required this.prompt,
    required this.userAnswer,
    required this.correctAnswer,
    required this.correct,
    required this.failedStep,
    required this.mode,
    required this.steps,
    required this.reviewSlot,
    required this.repairWrongId,
    this.bookWrong = true,
  });

  final String trickId;
  final String prompt;
  final String userAnswer;
  final String correctAnswer;
  final bool correct;
  final int? failedStep;
  final String mode;
  final List<StepAsk> steps;
  final int? reviewSlot;
  final String? repairWrongId;
  final bool bookWrong;
}

class PracticeEffect {
  const PracticeEffect(this.view, {this.attempt, this.wait = false});

  final PracticeView view;
  final AttemptDraft? attempt;
  final bool wait;
}

PracticeEffect practiceReplace(PracticeView view, String draft) {
  if (!view.active ||
      view.locked ||
      view.phase == 'done' ||
      view.current == null) {
    return PracticeEffect(view);
  }
  if (!legalDraft(draft) || draft == view.draft) return PracticeEffect(view);
  return PracticeEffect(view.copy(draft: draft, clearMark: true));
}

PracticeEffect practiceKey(PracticeView view, String key) {
  if (!view.active ||
      view.locked ||
      view.phase == 'done' ||
      view.current == null) {
    return PracticeEffect(view);
  }
  final next = applyKey(view.draft, key);
  if (next == null) return PracticeEffect(view);
  return PracticeEffect(view.copy(draft: next, clearMark: true));
}

PracticeEffect practiceSubmit(PracticeView view) {
  if (!view.active ||
      view.locked ||
      view.phase == 'done' ||
      view.current == null) {
    return PracticeEffect(view);
  }
  if (view.draft.trim().isEmpty) return PracticeEffect(view);
  final item = view.current!;
  if (view.showingSteps) {
    final step = item.steps[view.stepIndex];
    if (!sameNumber(view.draft, step.answer)) {
      return PracticeEffect(
        view.copy(
          mark: 'wrong',
          failedStep: view.failedStep ?? step.number,
          dirtyMiss: true,
          firstWrongInput: view.firstWrongInput ?? view.draft,
        ),
      );
    }
    final lastStep = view.stepIndex + 1 >= item.steps.length;
    if (!lastStep) {
      return PracticeEffect(
        view.copy(
          stepIndex: view.stepIndex + 1,
          draft: '',
          clearMark: true,
          locked: false,
        ),
      );
    }
    final correct = view.shownWrongFinal == null && !view.dirtyMiss;
    final settled = _afterItem(view, item, correct: correct);
    return PracticeEffect(
      practiceAdvance(settled).view,
      attempt: _draft(view, item, correct: correct),
    );
  }
  if (!sameNumber(view.draft, item.finalAnswer)) {
    return PracticeEffect(
      view.copy(
        phase: 'locate',
        stepIndex: 0,
        draft: '',
        mark: 'wrong',
        shownWrongFinal: view.draft,
        firstWrongInput: view.draft,
        locked: false,
      ),
    );
  }
  return PracticeEffect(
    _afterItem(view, item, correct: true),
    attempt: _draft(view, item, correct: true, mode: 'final'),
    wait: true,
  );
}

PracticeEffect practiceAdvance(PracticeView view) {
  if (view.pending == null) return PracticeEffect(view);
  if (view.pending == 'step') {
    return PracticeEffect(
      view.copy(
        stepIndex: view.stepIndex + 1,
        draft: '',
        clearMark: true,
        locked: false,
        clearPending: true,
      ),
    );
  }
  final next = view.index + 1;
  final finished = view.current;
  final correct = view.mark == 'correct';
  final answer = finished == null
      ? null
      : (correct
            ? finished.finalAnswer
            : (view.firstWrongInput ?? view.shownWrongFinal ?? view.draft));
  if (next >= view.items.length) {
    return PracticeEffect(
      view.copy(
        index: next,
        phase: 'done',
        draft: '',
        clearMark: true,
        locked: false,
        clearPending: true,
        previousPrompt: finished?.prompt,
        previousAnswer: answer,
        previousCorrect: finished == null ? null : correct,
      ),
    );
  }
  final item = view.items[next];
  final phase = item.review ? 'review' : (item.guided ? 'guided' : 'final');
  return PracticeEffect(
    view.copy(
      index: next,
      stepIndex: 0,
      draft: '',
      phase: phase,
      clearMark: true,
      locked: false,
      clearFailed: true,
      dirtyMiss: false,
      clearShown: true,
      clearPending: true,
      clearFirst: true,
      previousPrompt: finished?.prompt,
      previousAnswer: answer,
      previousCorrect: finished == null ? null : correct,
    ),
  );
}

PracticeView _afterItem(
  PracticeView view,
  Problem item, {
  required bool correct,
}) {
  final notes = [...view.missedNotes];
  final misses = [...view.misses];
  if (!correct) {
    final step = view.failedStep;
    notes.add(
      step == null
          ? 'Final answer on ${item.prompt}'
          : 'Step $step on ${item.prompt}',
    );
    misses.add(
      RoundMiss(
        trickId: item.trickId,
        prompt: item.prompt,
        userAnswer: view.firstWrongInput ?? view.shownWrongFinal ?? view.draft,
        correctAnswer: item.finalAnswer,
        failedStep: view.failedStep,
        steps: item.steps,
      ),
    );
  }
  final userAnswer = correct
      ? item.finalAnswer
      : (view.firstWrongInput ?? view.shownWrongFinal ?? view.draft);
  return view.copy(
    mark: correct ? 'correct' : null,
    clearMark: !correct,
    locked: true,
    pending: 'item',
    correctCount: view.correctCount + (correct ? 1 : 0),
    missedNotes: notes,
    misses: misses,
    answers: [
      ...view.answers,
      TrainingQuestion(
        question: item.prompt,
        userAnswer: userAnswer,
        rightAnswer: item.finalAnswer,
        isCorrect: correct,
      ),
    ],
  );
}

AttemptDraft _draft(
  PracticeView view,
  Problem item, {
  required bool correct,
  String? mode,
}) {
  final resolvedMode =
      mode ??
      (view.phase == 'final' || view.phase == 'locate' ? 'final' : 'guided');
  return AttemptDraft(
    trickId: item.trickId,
    prompt: item.prompt,
    userAnswer: correct
        ? item.finalAnswer
        : (view.firstWrongInput ?? view.shownWrongFinal ?? view.draft),
    correctAnswer: item.finalAnswer,
    correct: correct,
    failedStep: correct ? null : view.failedStep,
    mode: resolvedMode,
    steps: item.steps,
    reviewSlot: item.reviewSlot,
    repairWrongId: item.repairWrongId ?? view.repairWrongId,
    bookWrong: false,
  );
}

class SpeedView {
  const SpeedView({
    required this.learnerId,
    required this.grade,
    required this.config,
    required this.items,
    required this.index,
    required this.draft,
    required this.correct,
    required this.answered,
    required this.remainingMs,
    required this.elapsedMs,
    required this.paused,
    required this.done,
    required this.locked,
    required this.mark,
    required this.active,
    required this.previousBest,
    this.previousPrompt,
    this.previousAnswer,
    this.previousCorrect,
    this.misses = const [],
    this.answers = const [],
    this.recordType = '',
    this.logId = '',
    this.level = 0,
    this.correctStreak = 0,
    this.wrongStreak = 0,
  });

  final String learnerId;
  final String grade;
  final SpeedConfig config;
  final List<Problem> items;
  final int index;
  final String draft;
  final int correct;
  final int answered;
  final int remainingMs;
  final int elapsedMs;
  final bool paused;
  final bool done;
  final bool locked;
  final String? mark;
  final bool active;
  final int previousBest;

  Problem? get current =>
      index >= 0 && index < items.length ? items[index] : null;
  final String? previousPrompt;
  final String? previousAnswer;
  final bool? previousCorrect;
  final List<RoundMiss> misses;
  final List<TrainingQuestion> answers;

  /// How this round should appear in the practice log: daily, speed, or a fact.
  final String recordType;

  /// Stable id for this round's practice-log row, including a partial one.
  final String logId;

  /// Band inside the current digit mode. A streak never changes the mode.
  final int level;
  final int correctStreak;
  final int wrongStreak;

  int get roundCount {
    if (config.limitMode != 'count') return config.limitValue;
    if (items.isEmpty) return config.limitValue;
    return min(config.limitValue, items.length);
  }

  int get problemsLeft =>
      config.limitMode == 'count' ? max(0, roundCount - answered) : 0;

  bool get warning => config.limitMode == 'time'
      ? remainingMs <= 30000
      : problemsLeft <= 3 && problemsLeft > 0;

  factory SpeedView.start({
    required String learnerId,
    required String grade,
    required SpeedConfig config,
    required List<Problem> items,
    required int previousBest,
    String recordType = 'speed',
    int level = 0,
  }) {
    return SpeedView(
      learnerId: learnerId,
      grade: grade,
      config: config,
      items: items,
      index: 0,
      draft: '',
      correct: 0,
      answered: 0,
      remainingMs: config.limitMode == 'time' ? config.limitValue * 1000 : 0,
      elapsedMs: 0,
      paused: false,
      done: false,
      locked: false,
      mark: null,
      active: true,
      previousBest: previousBest,
      recordType: recordType,
      logId: newId(),
      level: level,
    );
  }

  SpeedView copy({
    List<Problem>? items,
    int? index,
    String? draft,
    int? correct,
    int? answered,
    int? remainingMs,
    int? elapsedMs,
    bool? paused,
    bool? done,
    bool? locked,
    String? mark,
    bool clearMark = false,
    bool? active,
    String? previousPrompt,
    String? previousAnswer,
    bool? previousCorrect,
    List<RoundMiss>? misses,
    List<TrainingQuestion>? answers,
    String? logId,
    int? level,
    int? correctStreak,
    int? wrongStreak,
  }) {
    return SpeedView(
      learnerId: learnerId,
      grade: grade,
      config: config,
      items: items ?? this.items,
      index: index ?? this.index,
      draft: draft ?? this.draft,
      correct: correct ?? this.correct,
      answered: answered ?? this.answered,
      remainingMs: remainingMs ?? this.remainingMs,
      elapsedMs: elapsedMs ?? this.elapsedMs,
      paused: paused ?? this.paused,
      done: done ?? this.done,
      locked: locked ?? this.locked,
      mark: clearMark ? null : (mark ?? this.mark),
      active: active ?? this.active,
      previousBest: previousBest,
      previousPrompt: previousPrompt ?? this.previousPrompt,
      previousAnswer: previousAnswer ?? this.previousAnswer,
      previousCorrect: previousCorrect ?? this.previousCorrect,
      misses: misses ?? this.misses,
      answers: answers ?? this.answers,
      recordType: recordType,
      logId: logId ?? this.logId,
      level: level ?? this.level,
      correctStreak: correctStreak ?? this.correctStreak,
      wrongStreak: wrongStreak ?? this.wrongStreak,
    );
  }

  Map<String, Object?> toJson() => {
    'learnerId': learnerId,
    'grade': grade,
    'config': config.toJson(),
    'items': items.map((item) => item.toJson()).toList(),
    'index': index,
    'draft': draft,
    'correct': correct,
    'answered': answered,
    'remainingMs': remainingMs,
    'elapsedMs': elapsedMs,
    'paused': paused,
    'done': done,
    'locked': locked,
    'mark': mark,
    'active': active,
    'previousBest': previousBest,
    'previousPrompt': previousPrompt,
    'previousAnswer': previousAnswer,
    'previousCorrect': previousCorrect,
    'misses': misses.map((miss) => miss.toJson()).toList(),
    'answers': answers.map((item) => item.toJson()).toList(),
    'recordType': recordType,
    'logId': logId,
    'level': level,
    'correctStreak': correctStreak,
    'wrongStreak': wrongStreak,
  };

  factory SpeedView.fromJson(Map<String, dynamic> json) {
    return SpeedView(
      learnerId: json['learnerId'] as String,
      grade: json['grade'] as String,
      config: SpeedConfig.fromJson(json['config'] as Map<String, dynamic>),
      items: (json['items'] as List)
          .map((item) => Problem.fromJson(item as Map<String, dynamic>))
          .toList(),
      index: json['index'] as int? ?? 0,
      draft: json['draft'] as String? ?? '',
      correct: json['correct'] as int? ?? 0,
      answered: json['answered'] as int? ?? 0,
      remainingMs: json['remainingMs'] as int? ?? 0,
      elapsedMs: json['elapsedMs'] as int? ?? 0,
      paused: json['paused'] as bool? ?? false,
      done: json['done'] as bool? ?? false,
      locked: json['locked'] as bool? ?? false,
      mark: json['mark'] as String?,
      active: json['active'] as bool? ?? true,
      previousBest: json['previousBest'] as int? ?? 0,
      previousPrompt: json['previousPrompt'] as String?,
      previousAnswer: json['previousAnswer'] as String?,
      previousCorrect: json['previousCorrect'] as bool?,
      misses: (json['misses'] as List? ?? const [])
          .map((item) => RoundMiss.fromJson(item as Map<String, dynamic>))
          .toList(),
      answers: TrainingQuestion.listFrom(json['answers']),
      recordType: json['recordType'] as String? ?? '',
      logId: _keptLogId(json['logId']),
      level: json['level'] as int? ?? 0,
      correctStreak: json['correctStreak'] as int? ?? 0,
      wrongStreak: json['wrongStreak'] as int? ?? 0,
    );
  }
}

String _keptLogId(Object? stored) {
  final id = stored as String? ?? '';
  return id.isEmpty ? newId() : id;
}

class SpeedEffect {
  const SpeedEffect(
    this.view, {
    this.attempt,
    this.wait = false,
    this.finished = false,
  });

  final SpeedView view;
  final AttemptDraft? attempt;
  final bool wait;
  final bool finished;
}

bool _plainSpeed(Problem item) {
  return item.trickId.startsWith('speed:') &&
      plainDigitOperation(item.prompt) != null;
}

List<Problem> retargetDigitTail(
  SpeedView view,
  int start,
  int level,
  Random rng,
) {
  final daily =
      view.recordType == 'daily' ||
      (view.recordType.isEmpty && isDailyPractice(view.config, view.grade));
  final items = [...view.items];
  final used = <String>{};
  final seen = <String>{};
  for (var i = 0; i < items.length; i++) {
    final replacing = i >= start && (!daily || _plainSpeed(items[i]));
    if (replacing) continue;
    seen.add(shownQuestion(items[i]));
    final key = plainDigitKey(items[i].prompt);
    if (key != null) used.add(key);
  }
  for (var i = max(0, start); i < items.length; i++) {
    if (daily && !_plainSpeed(items[i])) continue;
    final operation = daily ? plainDigitOperation(items[i].prompt) : null;
    Problem? picked;
    for (var attempt = 0; attempt < 12; attempt++) {
      final before = used.length;
      final problem = nextDigitProblem(
        view.config,
        view.grade,
        rng,
        level: level,
        used: used,
        operation: operation,
      );
      if (used.length == before) break;
      if (seen.add(shownQuestion(problem))) {
        picked = problem;
        break;
      }
    }
    if (picked == null) {
      if (!daily) return items.sublist(0, i);
      continue;
    }
    items[i] = picked;
  }
  return items;
}

bool speedEnded(SpeedView view) {
  if (view.items.isNotEmpty && view.answered >= view.items.length) return true;
  final limit = view.config.limitMode == 'count' ? view.config.limitValue : 10;
  return view.answered >= limit;
}

SpeedEffect speedReplace(SpeedView view, String draft) {
  if (!view.active ||
      view.locked ||
      view.paused ||
      view.done ||
      view.current == null) {
    return SpeedEffect(view);
  }
  if (!legalDraft(draft) || draft == view.draft) return SpeedEffect(view);
  return SpeedEffect(view.copy(draft: draft, clearMark: true));
}

SpeedEffect speedKey(SpeedView view, String key) {
  if (!view.active ||
      view.locked ||
      view.paused ||
      view.done ||
      view.current == null) {
    return SpeedEffect(view);
  }
  final next = applyKey(view.draft, key);
  if (next == null) return SpeedEffect(view);
  return SpeedEffect(view.copy(draft: next, clearMark: true));
}

SpeedEffect speedSubmit(SpeedView view) {
  if (!view.active ||
      view.locked ||
      view.paused ||
      view.done ||
      view.current == null) {
    return SpeedEffect(view);
  }
  if (view.draft.trim().isEmpty) return SpeedEffect(view);
  final item = view.current!;
  final correct = sameNumber(view.draft, item.finalAnswer);
  final answered = view.answered + 1;
  final misses = [
    ...view.misses,
    if (!correct)
      RoundMiss(
        trickId: item.trickId,
        prompt: item.prompt,
        userAnswer: view.draft,
        correctAnswer: item.finalAnswer,
        failedStep: 1,
        steps: item.steps,
      ),
  ];
  final answers = [
    ...view.answers,
    TrainingQuestion(
      question: item.prompt,
      userAnswer: view.draft,
      rightAnswer: item.finalAnswer,
      isCorrect: correct,
    ),
  ];
  final next = view.copy(
    draft: '',
    correct: view.correct + (correct ? 1 : 0),
    answered: answered,
    clearMark: true,
    locked: true,
    index: view.index + 1,
    previousPrompt: item.prompt,
    previousAnswer: view.draft,
    previousCorrect: correct,
    misses: misses,
    answers: answers,
  );
  final finished = speedEnded(next);
  return SpeedEffect(
    finished ? next.copy(done: true) : next,
    attempt: AttemptDraft(
      trickId: item.trickId,
      prompt: item.prompt,
      userAnswer: view.draft,
      correctAnswer: item.finalAnswer,
      correct: correct,
      failedStep: correct ? null : 1,
      mode: 'speed',
      steps: item.steps,
      reviewSlot: null,
      repairWrongId: null,
      bookWrong: false,
    ),
    wait: !finished,
    finished: finished,
  );
}

SpeedEffect speedTick(SpeedView view, int elapsedMs) {
  if (!view.active || view.paused || view.done) {
    return SpeedEffect(view);
  }
  return SpeedEffect(view.copy(elapsedMs: view.elapsedMs + elapsedMs));
}

SpeedEffect speedReveal(SpeedView view, Random rng) {
  if (!view.active || view.done) return SpeedEffect(view);
  var next = view.copy(locked: false, clearMark: true);
  if (next.current == null && next.config.limitMode == 'time') {
    final used = <String>{};
    final seen = <String>{
      for (final item in next.items) shownQuestion(item),
    };
    for (final item in next.items) {
      final key = plainDigitKey(item.prompt);
      if (key != null) used.add(key);
    }
    final drill = digitDrillApplies(next.config, next.grade);
    final more = <Problem>[];
    var guard = 0;
    while (more.length < 10 && guard < 80) {
      guard += 1;
      final before = used.length;
      final problem = nextSpeedProblem(
        next.config,
        next.grade,
        rng,
        level: next.level,
        used: drill ? used : null,
      );
      if (drill && used.length == before) break;
      if (seen.add(shownQuestion(problem))) more.add(problem);
    }
    if (more.isNotEmpty) next = next.copy(items: [...next.items, ...more]);
  }
  return SpeedEffect(next);
}

SpeedEffect speedPause(SpeedView view, {required bool paused}) {
  if (!view.active || view.done) return SpeedEffect(view);
  return SpeedEffect(view.copy(paused: paused, clearMark: paused));
}
