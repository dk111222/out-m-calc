import 'core.dart';

/// One answered problem inside a finished practice.
class TrainingQuestion {
  const TrainingQuestion({
    required this.question,
    required this.userAnswer,
    required this.rightAnswer,
    required this.isCorrect,
  });

  final String question;
  final String userAnswer;
  final String rightAnswer;
  final bool isCorrect;

  Map<String, Object?> toJson() => {
    'question': question,
    'userAnswer': userAnswer,
    'rightAnswer': rightAnswer,
    'isCorrect': isCorrect,
  };

  factory TrainingQuestion.fromJson(Map<dynamic, dynamic> json) {
    return TrainingQuestion(
      question: json['question'] as String? ?? '',
      userAnswer: json['userAnswer'] as String? ?? '',
      rightAnswer: json['rightAnswer'] as String? ?? '',
      isCorrect: json['isCorrect'] as bool? ?? false,
    );
  }

  static List<TrainingQuestion> listFrom(Object? raw) {
    if (raw is! List) return const [];
    return [
      for (final item in raw)
        if (item is Map) TrainingQuestion.fromJson(item),
    ];
  }
}

/// One finished practice. Several of these make a child's day.
class TrainingPractice {
  const TrainingPractice({
    required this.id,
    required this.learnerId,
    required this.type,
    required this.questionCount,
    required this.correctCount,
    required this.durationMs,
    required this.finishedAt,
    required this.questionItems,
  });

  final String id;
  final String learnerId;
  final String type;
  final int questionCount;
  final int correctCount;
  final int durationMs;
  final DateTime finishedAt;
  final List<TrainingQuestion> questionItems;

  Map<String, Object?> toJson() => {
    'id': id,
    'learnerId': learnerId,
    'type': type,
    'questionCount': questionCount,
    'correctCount': correctCount,
    'durationMs': durationMs,
    'finishedAt': finishedAt.toUtc().toIso8601String(),
    'questionItems': questionItems.map((item) => item.toJson()).toList(),
  };

  factory TrainingPractice.fromJson(Map<dynamic, dynamic> json) {
    final items = TrainingQuestion.listFrom(json['questionItems']);
    return TrainingPractice(
      id: json['id'] as String? ?? '',
      learnerId: json['learnerId'] as String? ?? '',
      type: json['type'] as String? ?? 'speed',
      questionCount: json['questionCount'] as int? ?? items.length,
      correctCount: json['correctCount'] as int? ?? 0,
      durationMs: json['durationMs'] as int? ?? 0,
      finishedAt:
          DateTime.tryParse(json['finishedAt'] as String? ?? '')?.toUtc() ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      questionItems: items,
    );
  }
}

/// A child's practice on one calendar day. Built from [TrainingPractice] rows.
class TrainingDay {
  const TrainingDay({
    required this.childId,
    required this.childName,
    required this.childAvatar,
    required this.practiceDate,
    required this.practiceList,
  });

  final String childId;
  final String childName;
  final String childAvatar;
  final String practiceDate;
  final List<TrainingPractice> practiceList;

  int get questionCount =>
      practiceList.fold(0, (sum, item) => sum + item.questionCount);

  int get correctCount =>
      practiceList.fold(0, (sum, item) => sum + item.correctCount);

  int get durationMs =>
      practiceList.fold(0, (sum, item) => sum + item.durationMs);

  int get accuracy {
    final asked = questionCount;
    if (asked <= 0) return 0;
    return ((correctCount * 100) / asked).round();
  }
}

/// Keeps a finished practice when it is still inside the last 30 days.
bool trainingIsRecent(DateTime finishedAt, DateTime now) {
  return withinRecentDays(finishedAt, now);
}

/// Groups a child's recent practices into days, newest day first.
List<TrainingDay> groupTrainingDays({
  required String childId,
  required String childName,
  required String childAvatar,
  required List<TrainingPractice> practices,
  required DateTime now,
}) {
  final recent =
      practices.where((item) => trainingIsRecent(item.finishedAt, now)).toList()
        ..sort((a, b) => b.finishedAt.compareTo(a.finishedAt));
  final byDate = <String, List<TrainingPractice>>{};
  for (final practice in recent) {
    final key = formatYmd(practice.finishedAt.toLocal());
    byDate.putIfAbsent(key, () => []).add(practice);
  }
  final days = [
    for (final entry in byDate.entries)
      TrainingDay(
        childId: childId,
        childName: childName,
        childAvatar: childAvatar,
        practiceDate: entry.key,
        practiceList: entry.value,
      ),
  ]..sort((a, b) => b.practiceDate.compareTo(a.practiceDate));
  return days;
}

/// A short key stored with a speed round so the record page can name it.
String speedTrainingType(SpeedConfig config, String grade) {
  if (isDailyPractice(config, grade)) return 'daily';
  for (final drill in factDrills(grade)) {
    final other = drill.config;
    if (other.operation == config.operation &&
        other.digitMin == config.digitMin &&
        other.digitMax == config.digitMax &&
        other.limitMode == config.limitMode &&
        other.limitValue == config.limitValue) {
      return 'fact:${drill.title}';
    }
  }
  return 'speed';
}
