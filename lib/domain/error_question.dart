import 'core.dart';

/// One missed problem, shaped for the mistake book.
///
/// The stored row is still [WrongItem]. This is the view the mistake page uses,
/// including the child name and the practice the miss came from.
class ErrorQuestion {
  const ErrorQuestion({
    required this.id,
    required this.childId,
    required this.childName,
    required this.question,
    required this.userAnswer,
    required this.rightAnswer,
    required this.practiceType,
    required this.practiceTime,
    required this.isMastered,
    required this.practiceId,
    required this.trickId,
    required this.stepsJson,
  });

  final String id;
  final String childId;
  final String childName;
  final String question;
  final String userAnswer;
  final String rightAnswer;
  final String practiceType;
  final DateTime practiceTime;
  final bool isMastered;
  final String practiceId;
  final String trickId;
  final String stepsJson;

  factory ErrorQuestion.fromWrong(WrongItem item, String childName) {
    return ErrorQuestion(
      id: item.id,
      childId: item.learnerId,
      childName: childName,
      question: item.prompt,
      userAnswer: item.userAnswer,
      rightAnswer: item.correctAnswer,
      practiceType: _typeOf(item),
      practiceTime: item.createdAt,
      isMastered: item.reviewedOk,
      practiceId: item.practiceId,
      trickId: item.trickId,
      stepsJson: item.stepsJson,
    );
  }
}

enum ErrorRange { week, month }

/// Which mistake rows the filter keeps: still open, already fixed, or both.
enum ErrorStatus { open, corrected, all }

bool errorMatchesStatus(bool mastered, ErrorStatus status) {
  return switch (status) {
    ErrorStatus.open => !mastered,
    ErrorStatus.corrected => mastered,
    ErrorStatus.all => true,
  };
}

/// Keeps a mistake when it falls inside the selected range.
bool errorInRange(DateTime time, DateTime now, ErrorRange range) {
  final days = switch (range) {
    ErrorRange.week => 7,
    ErrorRange.month => 30,
  };
  final cutoff = now.toUtc().subtract(Duration(days: days));
  return !time.toUtc().isBefore(cutoff);
}

String _typeOf(WrongItem item) {
  if (item.practiceType.isNotEmpty) return item.practiceType;
  if (item.trickId.startsWith('scan')) return 'scan';
  if (item.trickId.isEmpty) return 'speed';
  return 'trick:${item.trickId}';
}
