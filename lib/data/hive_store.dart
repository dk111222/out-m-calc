import 'package:hive_flutter/hive_flutter.dart';

import '../domain/core.dart';
import '../domain/store.dart';
import '../domain/training_record.dart';

class HiveAppStore implements AppStore {
  static bool _hiveReady = false;
  bool _ready = false;
  bool childMode = false;
  String? sessionLearnerId;

  late Box<Map> _learners;
  late Box<Map> _settings;
  late Box<Map> _attempts;
  late Box<Map> _wrongs;
  late Box<Map> _speeds;
  late Box<Map> _mastery;
  late Box<Map> _assignments;
  late Box<Map> _snapshots;
  late Box<Map> _certificates;
  late Box<Map> _training;

  /// Boxes needed only after the first home frame (practice history, etc.).
  Future<void> _rest = Future<void>.value();

  @override
  void setSession({required bool childMode, String? learnerId}) {
    this.childMode = childMode;
    sessionLearnerId = learnerId;
  }

  void _check(String learnerId) {
    if (childMode && sessionLearnerId != learnerId) {
      throw StateError('This session cannot open that learner.');
    }
  }

  void _adult() {
    if (childMode) throw StateError('A parent needs to open this.');
  }

  /// Opens the boxes that paint the home page. History boxes open in parallel
  /// afterward via [ensureFull] so first launch is not blocked on nine files.
  @override
  Future<void> init({String? path}) async {
    if (_ready) return;
    if (!_hiveReady) {
      if (path == null) {
        await Hive.initFlutter();
      } else {
        Hive.init(path);
      }
      _hiveReady = true;
    }
    final critical = await Future.wait([
      Hive.openBox<Map>('learners'),
      Hive.openBox<Map>('device_settings'),
      Hive.openBox<Map>('assignments'),
      Hive.openBox<Map>('session_snapshots'),
    ]);
    _learners = critical[0];
    _settings = critical[1];
    _assignments = critical[2];
    _snapshots = critical[3];
    if (_settings.get('device') == null) {
      final fresh = DeviceSettings.fresh();
      await _settings.put('device', _settingsToMap(fresh));
    }
    _ready = true;
    _rest = _openRest();
  }

  Future<void> _openRest() async {
    final opened = await Future.wait([
      Hive.openBox<Map>('attempts'),
      Hive.openBox<Map>('wrong_items'),
      Hive.openBox<Map>('speed_rounds'),
      Hive.openBox<Map>('mastery'),
      Hive.openBox<Map>('certificates'),
      Hive.openBox<Map>('training_records'),
    ]);
    _attempts = opened[0];
    _wrongs = opened[1];
    _speeds = opened[2];
    _mastery = opened[3];
    _certificates = opened[4];
    _training = opened[5];
  }

  /// Wait until practice-history boxes are open. Home paint does not need this.
  Future<void> ensureFull() => _rest;

  Future<void> close() async {
    if (!_ready) return;
    await ensureFull();
    await Hive.close();
    _ready = false;
    _hiveReady = false;
    _rest = Future<void>.value();
  }

  @override
  Future<DeviceSettings> readSettings() async {
    final raw = _settings.get('device');
    if (raw == null) return DeviceSettings.fresh();
    return _settingsFromMap(raw);
  }

  @override
  Future<void> saveSettings(DeviceSettings settings) async {
    await _settings.put('device', _settingsToMap(settings));
  }

  @override
  Future<void> wipe() async {
    _adult();
    await ensureFull();
    await _attempts.clear();
    await _wrongs.clear();
    await _speeds.clear();
    await _mastery.clear();
    await _assignments.clear();
    await _snapshots.clear();
    await _certificates.clear();
    await _training.clear();
    await _learners.clear();
    final notes = [
      for (final key in _settings.keys)
        if (key is String &&
            (key.startsWith('report-note:') ||
                key.startsWith('speed-setup:') ||
                key.startsWith('practice-level:')))
          key,
    ];
    if (notes.isNotEmpty) await _settings.deleteAll(notes);
    await _settings.delete('feedback');
    await _settings.delete('device');
    await _settings.put('device', _settingsToMap(DeviceSettings.fresh()));
  }

  @override
  Future<void> clearLearningRecords() async {
    _adult();
    await ensureFull();
    await _attempts.clear();
    await _wrongs.clear();
    await _speeds.clear();
    await _mastery.clear();
    await _assignments.clear();
    await _snapshots.clear();
    await _certificates.clear();
    await _training.clear();
    final notes = [
      for (final key in _settings.keys)
        if (key is String &&
            (key.startsWith('report-note:') ||
                key.startsWith('practice-level:')))
          key,
    ];
    if (notes.isNotEmpty) await _settings.deleteAll(notes);
    final now = DateTime.now().toUtc();
    for (final key in _learners.keys.toList()) {
      final raw = _learners.get(key);
      if (raw == null) continue;
      final learner = _learnerFromMap(raw).copyWith(
        streakCount: 0,
        clearLastDate: true,
        clearSkip: true,
        seenLessons: const {},
        clearNotice: true,
        updatedAt: now,
      );
      await _learners.put(key, _learnerToMap(learner));
    }
  }

  @override
  Future<List<Learner>> readLearners() async {
    final all = _learners.values.map(_learnerFromMap).toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    if (!childMode) return all;
    return all.where((learner) => learner.id == sessionLearnerId).toList();
  }

  @override
  Future<void> saveLearner(Learner learner) async {
    _check(learner.id);
    await _learners.put(learner.id, _learnerToMap(learner));
  }

  @override
  Future<void> deleteLearner(String id) async {
    _adult();
    await ensureFull();
    await _deleteWhere(_attempts, (map) => map['learnerId'] == id);
    await _deleteWhere(_wrongs, (map) => map['learnerId'] == id);
    await _deleteWhere(_speeds, (map) => map['learnerId'] == id);
    await _deleteWhere(_mastery, (map) => map['learnerId'] == id);
    await _deleteWhere(_assignments, (map) => map['learnerId'] == id);
    await _snapshots.delete(id);
    await _deleteWhere(_certificates, (map) => map['learnerId'] == id);
    await _deleteWhere(_training, (map) => map['learnerId'] == id);
    await _settings.delete('report-note:$id');
    await _settings.delete('speed-setup:$id');
    await _settings.delete('practice-level:$id:daily');
    await _settings.delete('practice-level:$id:speed');
    await _learners.delete(id);
    final settings = await readSettings();
    if (settings.activeLearnerId == id) {
      await saveSettings(
        settings.copyWith(clearActive: true, updatedAt: DateTime.now().toUtc()),
      );
    }
  }

  Future<void> _deleteWhere(Box<Map> box, bool Function(Map map) test) async {
    final keys = <dynamic>[];
    for (final key in box.keys) {
      final value = box.get(key);
      if (value != null && test(value)) keys.add(key);
    }
    await box.deleteAll(keys);
  }

  @override
  Future<void> putAttempt(Attempt attempt) async {
    _check(attempt.learnerId);
    await ensureFull();
    if (_attempts.containsKey(attempt.id)) return;
    await _attempts.put(attempt.id, {
      'id': attempt.id,
      'learnerId': attempt.learnerId,
      'trickId': attempt.trickId,
      'prompt': attempt.prompt,
      'userAnswer': attempt.userAnswer,
      'correctAnswer': attempt.correctAnswer,
      'correct': attempt.correct,
      'failedStep': attempt.failedStep,
      'mode': attempt.mode,
      'createdAt': attempt.createdAt.toUtc().toIso8601String(),
    });
  }

  @override
  Future<List<Attempt>> attempts(String learnerId) async {
    _check(learnerId);
    await ensureFull();
    return _attempts.values
        .where((map) => map['learnerId'] == learnerId)
        .map(_attemptFromMap)
        .toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  }

  @override
  Future<void> putWrong(WrongItem item) async {
    _check(item.learnerId);
    await ensureFull();
    if (_wrongs.containsKey(item.id)) return;
    await _wrongs.put(item.id, _wrongToMap(item));
    await _dropOldWrongs(item.learnerId, DateTime.now());
  }

  @override
  Future<void> saveWrong(WrongItem item) async {
    _check(item.learnerId);
    await ensureFull();
    await _wrongs.put(item.id, _wrongToMap(item));
    await _dropOldWrongs(item.learnerId, DateTime.now());
  }

  @override
  Future<List<WrongItem>> wrongs(String learnerId, {DateTime? now}) async {
    _check(learnerId);
    await ensureFull();
    await _dropOldWrongs(learnerId, now ?? DateTime.now());
    return _wrongs.values
        .where((map) => map['learnerId'] == learnerId)
        .map(_wrongFromMap)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  Future<void> _dropOldWrongs(String learnerId, DateTime now) async {
    final drop = <dynamic>[];
    for (final key in _wrongs.keys) {
      final raw = _wrongs.get(key);
      if (raw == null || raw['learnerId'] != learnerId) continue;
      final created = DateTime.tryParse(raw['createdAt'] as String? ?? '');
      if (created == null || !withinRecentDays(created, now)) drop.add(key);
    }
    if (drop.isNotEmpty) await _wrongs.deleteAll(drop);
  }

  @override
  Future<void> deleteWrong(String learnerId, String id) async {
    _check(learnerId);
    await ensureFull();
    final raw = _wrongs.get(id);
    if (raw == null || raw['learnerId'] != learnerId) return;
    await _wrongs.delete(id);
  }

  @override
  Future<void> saveMastery(Mastery mastery) async {
    _check(mastery.learnerId);
    await ensureFull();
    await _mastery.put(mastery.key, {
      'learnerId': mastery.learnerId,
      'trickId': mastery.trickId,
      'rate': mastery.rate,
      'mastered': mastery.mastered,
      'masteredAt': mastery.masteredAt?.toUtc().toIso8601String(),
      'masteredOn': mastery.masteredOn,
      'consecutive': mastery.consecutive,
      'review3Done': mastery.review3Done,
      'review14Done': mastery.review14Done,
      'createdAt': mastery.createdAt.toUtc().toIso8601String(),
      'updatedAt': mastery.updatedAt.toUtc().toIso8601String(),
    });
  }

  @override
  Future<Mastery?> mastery(String learnerId, String trickId) async {
    _check(learnerId);
    await ensureFull();
    final raw = _mastery.get('$learnerId:$trickId');
    if (raw == null) return null;
    return _masteryFromMap(raw);
  }

  @override
  Future<List<Mastery>> masteries(String learnerId) async {
    _check(learnerId);
    await ensureFull();
    return _mastery.values
        .where((map) => map['learnerId'] == learnerId)
        .map(_masteryFromMap)
        .toList();
  }

  @override
  Future<void> saveSpeed(SpeedRound round) async {
    _check(round.learnerId);
    await ensureFull();
    await _speeds.put(round.id, {
      'id': round.id,
      'learnerId': round.learnerId,
      'operation': round.operation,
      'digitMin': round.digitMin,
      'digitMax': round.digitMax,
      'limitMode': round.limitMode,
      'limitValue': round.limitValue,
      'correctCount': round.correctCount,
      'durationMs': round.durationMs,
      'createdAt': round.createdAt.toUtc().toIso8601String(),
      'source': round.source,
    });
  }

  @override
  Future<List<SpeedRound>> speeds(String learnerId) async {
    _check(learnerId);
    await ensureFull();
    return _speeds.values
        .where((map) => map['learnerId'] == learnerId)
        .map(
          (map) => SpeedRound(
            id: map['id'] as String,
            learnerId: map['learnerId'] as String,
            operation: map['operation'] as String,
            digitMin: map['digitMin'] as int,
            digitMax: map['digitMax'] as int,
            limitMode: map['limitMode'] as String,
            limitValue: map['limitValue'] as int,
            correctCount: map['correctCount'] as int,
            durationMs: map['durationMs'] as int,
            createdAt: DateTime.parse(map['createdAt'] as String),
            source: map['source'] as String? ?? '',
          ),
        )
        .toList();
  }

  @override
  Future<void> saveAssignment(Assignment assignment) async {
    _check(assignment.learnerId);
    if (assignment.status == 'open') {
      final stale = <dynamic>[];
      for (final key in _assignments.keys) {
        final map = _assignments.get(key);
        if (map == null) continue;
        if (map['learnerId'] == assignment.learnerId &&
            map['localDate'] == assignment.localDate &&
            map['status'] == 'open' &&
            map['id'] != assignment.id) {
          stale.add(key);
        }
      }
      for (final key in stale) {
        final map = Map<String, dynamic>.from(_assignments.get(key)!);
        map['status'] = 'replaced';
        map['updatedAt'] = DateTime.now().toUtc().toIso8601String();
        await _assignments.put(key, map);
      }
    }
    await _assignments.put(assignment.id, {
      'id': assignment.id,
      'learnerId': assignment.learnerId,
      'localDate': assignment.localDate,
      'kind': assignment.kind,
      'trickId': assignment.trickId,
      'speedConfig': assignment.speedConfig,
      'status': assignment.status,
      'createdAt': assignment.createdAt.toUtc().toIso8601String(),
      'updatedAt': assignment.updatedAt.toUtc().toIso8601String(),
    });
  }

  @override
  Future<Assignment?> openAssignment(String learnerId, String localDate) async {
    _check(learnerId);
    for (final map in _assignments.values) {
      if (map['learnerId'] == learnerId &&
          map['localDate'] == localDate &&
          map['status'] == 'open') {
        return _assignmentFromMap(map);
      }
    }
    return null;
  }

  @override
  Future<void> saveSnapshot(SessionSnapshot snapshot) async {
    _check(snapshot.learnerId);
    await _snapshots.put(snapshot.learnerId, {
      'learnerId': snapshot.learnerId,
      'module': snapshot.module,
      'trickId': snapshot.trickId,
      'localDate': snapshot.localDate,
      'payload': snapshot.payload,
      'updatedAt': snapshot.updatedAt.toUtc().toIso8601String(),
    });
  }

  @override
  Future<SessionSnapshot?> snapshot(String learnerId) async {
    _check(learnerId);
    final map = _snapshots.get(learnerId);
    if (map == null) return null;
    return SessionSnapshot(
      learnerId: map['learnerId'] as String,
      module: map['module'] as String,
      trickId: map['trickId'] as String?,
      localDate: map['localDate'] as String,
      payload: map['payload'] as String,
      updatedAt: DateTime.parse(map['updatedAt'] as String),
    );
  }

  @override
  Future<void> clearSnapshot(String learnerId) async {
    _check(learnerId);
    await _snapshots.delete(learnerId);
  }

  @override
  Future<void> saveCertificate(Certificate certificate) async {
    _check(certificate.learnerId);
    await ensureFull();
    await _certificates.put(certificate.id, {
      'id': certificate.id,
      'learnerId': certificate.learnerId,
      'kind': certificate.kind,
      'trickId': certificate.trickId,
      'speedRoundId': certificate.speedRoundId,
      'title': certificate.title,
      'issuedAt': certificate.issuedAt.toUtc().toIso8601String(),
    });
  }

  @override
  Future<List<Certificate>> certificates(String learnerId) async {
    _check(learnerId);
    await ensureFull();
    return _certificates.values
        .where((map) => map['learnerId'] == learnerId)
        .map(
          (map) => Certificate(
            id: map['id'] as String,
            learnerId: map['learnerId'] as String,
            kind: map['kind'] as String,
            trickId: map['trickId'] as String?,
            speedRoundId: map['speedRoundId'] as String?,
            title: map['title'] as String,
            issuedAt: DateTime.parse(map['issuedAt'] as String),
          ),
        )
        .toList();
  }

  /// Saves one finished practice. Rows older than 30 days are removed
  /// here and on read.
  @override
  Future<void> saveTraining(TrainingPractice practice, DateTime now) async {
    _check(practice.learnerId);
    await ensureFull();
    await _training.put(practice.id, practice.toJson());
    await _dropOldTraining(practice.learnerId, now);
  }

  @override
  Future<List<TrainingPractice>> readTraining(
    String learnerId,
    DateTime now,
  ) async {
    _check(learnerId);
    await ensureFull();
    await _dropOldTraining(learnerId, now);
    final rows = _training.values
        .where((map) => map['learnerId'] == learnerId)
        .map(TrainingPractice.fromJson)
        .toList();
    rows.sort((a, b) => b.finishedAt.compareTo(a.finishedAt));
    return rows;
  }

  Future<void> _dropOldTraining(String learnerId, DateTime now) async {
    final drop = <dynamic>[];
    for (final key in _training.keys) {
      final raw = _training.get(key);
      if (raw == null || raw['learnerId'] != learnerId) continue;
      final finished = DateTime.tryParse(raw['finishedAt'] as String? ?? '');
      if (finished == null || !trainingIsRecent(finished, now)) drop.add(key);
    }
    if (drop.isNotEmpty) await _training.deleteAll(drop);
  }

  @override
  Future<String> readReportNote(String learnerId) async {
    _check(learnerId);
    final raw = _settings.get('report-note:$learnerId');
    if (raw == null) return '';
    return raw['text'] as String? ?? '';
  }

  @override
  Future<void> saveReportNote(String learnerId, String note) async {
    _check(learnerId);
    final text = note.trim();
    if (text.isEmpty) {
      await _settings.delete('report-note:$learnerId');
      return;
    }
    await _settings.put('report-note:$learnerId', {'text': text});
  }

  @override
  Future<void> saveFeedback(String text, {String contact = ''}) async {
    final note = text.trim();
    if (note.isEmpty) return;
    final raw = _settings.get('feedback');
    final items = <Map<String, String>>[
      {
        'text': note,
        'contact': contact.trim(),
        'at': DateTime.now().toUtc().toIso8601String(),
      },
    ];
    final previous = raw?['items'];
    if (previous is List) {
      for (final item in previous) {
        if (items.length >= 30) break;
        if (item is! Map) continue;
        items.add({
          'text': item['text'] as String? ?? '',
          'contact': item['contact'] as String? ?? '',
          'at': item['at'] as String? ?? '',
        });
      }
    }
    await _settings.put('feedback', {'items': items});
  }

  @override
  Future<SpeedConfig?> readSpeedSetup(String learnerId) async {
    _check(learnerId);
    final raw = _settings.get('speed-setup:$learnerId');
    if (raw == null) return null;
    return SpeedConfig.fromJson(Map<String, dynamic>.from(raw));
  }

  @override
  Future<void> saveSpeedSetup(String learnerId, SpeedConfig config) async {
    _check(learnerId);
    await _settings.put('speed-setup:$learnerId', config.toJson());
  }

  @override
  Future<PracticeLevel> readPracticeLevel(
    String learnerId,
    String track,
  ) async {
    _check(learnerId);
    final raw = _settings.get('practice-level:$learnerId:$track');
    if (raw == null) return const PracticeLevel();
    return PracticeLevel.fromJson(Map<String, dynamic>.from(raw));
  }

  @override
  Future<void> savePracticeLevel(
    String learnerId,
    String track,
    PracticeLevel level,
  ) async {
    _check(learnerId);
    await _settings.put('practice-level:$learnerId:$track', level.toJson());
  }
}

Map<String, dynamic> _learnerToMap(Learner learner) => {
  'id': learner.id,
  'displayName': learner.displayName,
  'grade': learner.grade,
  'avatar': learner.avatar,
  'isGuest': learner.isGuest,
  'streakCount': learner.streakCount,
  'lastPracticeDate': learner.lastPracticeDate,
  'streakSkipWeek': learner.streakSkipWeek,
  'streakSkipUsed': learner.streakSkipUsed,
  'favorites': learner.favorites,
  'seenLessons': learner.seenLessons.entries
      .map((entry) => '${entry.key}|${entry.value}')
      .toList(),
  'streakNotice': learner.streakNotice,
  'createdAt': learner.createdAt.toUtc().toIso8601String(),
  'updatedAt': learner.updatedAt.toUtc().toIso8601String(),
};

Learner _learnerFromMap(Map map) {
  final seen = <String, String>{};
  for (final item in (map['seenLessons'] as List?) ?? const []) {
    final text = item.toString();
    final split = text.split('|');
    if (split.length == 2) seen[split[0]] = split[1];
  }
  return Learner(
    id: map['id'] as String,
    displayName: map['displayName'] as String? ?? 'Learner',
    grade: canonicalGrade(map['grade'] as String? ?? '1'),
    avatar: avatarIdFor(map['avatar'] as String?, map['id'] as String),
    isGuest: map['isGuest'] as bool? ?? false,
    streakCount: map['streakCount'] as int? ?? 0,
    lastPracticeDate: map['lastPracticeDate'] as String?,
    streakSkipWeek: map['streakSkipWeek'] as String?,
    streakSkipUsed: map['streakSkipUsed'] as bool? ?? false,
    favorites: ((map['favorites'] as List?) ?? const []).cast<String>(),
    seenLessons: seen,
    streakNotice: map['streakNotice'] as String?,
    createdAt: DateTime.parse(map['createdAt'] as String),
    updatedAt: DateTime.parse(map['updatedAt'] as String),
  );
}

Map<String, dynamic> _settingsToMap(DeviceSettings settings) => {
  'id': 'device',
  'parentPinHash': settings.parentPinHash,
  'pinSalt': settings.pinSalt,
  'telemetryEnabled': settings.telemetryEnabled,
  'activeLearnerId': settings.activeLearnerId,
  'extraLearnersUnlocked': settings.extraLearnersUnlocked,
  'printUnlocked': settings.printUnlocked,
  'accountEmail': settings.accountEmail,
  'accountPasswordHash': settings.accountPasswordHash,
  'accountSalt': settings.accountSalt,
  'accountProvider': settings.accountProvider,
  'accountSubject': settings.accountSubject,
  'accountName': settings.accountName,
  'accountAvatarPath': settings.accountAvatarPath,
  'signedIn': settings.signedIn,
  'subscriptionActive': settings.subscriptionActive,
  'themeMode': settings.themeMode,
  'textScale': settings.textScale,
  'language': settings.language,
  'soundEnabled': settings.soundEnabled,
  'readAloudEnabled': settings.readAloudEnabled,
  'bookWrongs': settings.bookWrongs,
  'photoCheckAgreed': settings.photoCheckAgreed,
  'pinFailCount': settings.pinFailCount,
  'pinLockedUntil': settings.pinLockedUntil?.toUtc().toIso8601String(),
  'createdAt': settings.createdAt.toUtc().toIso8601String(),
  'updatedAt': settings.updatedAt.toUtc().toIso8601String(),
};

DeviceSettings _settingsFromMap(Map map) => DeviceSettings(
  parentPinHash: map['parentPinHash'] as String?,
  pinSalt: map['pinSalt'] as String?,
  telemetryEnabled: map['telemetryEnabled'] as bool? ?? false,
  activeLearnerId: map['activeLearnerId'] as String?,
  extraLearnersUnlocked: map['extraLearnersUnlocked'] as bool? ?? true,
  printUnlocked: map['printUnlocked'] as bool? ?? true,
  accountEmail: map['accountEmail'] as String?,
  accountPasswordHash: map['accountPasswordHash'] as String?,
  accountSalt: map['accountSalt'] as String?,
  accountProvider: map['accountProvider'] as String?,
  accountSubject: map['accountSubject'] as String?,
  accountName: map['accountName'] as String?,
  accountAvatarPath: map['accountAvatarPath'] as String?,
  signedIn: map['signedIn'] as bool? ?? false,
  subscriptionActive: map['subscriptionActive'] as bool? ?? false,
  themeMode: map['themeMode'] as String? ?? 'system',
  textScale: map['textScale'] as String? ?? 'medium',
  language: map['language'] as String? ?? 'zh',
  soundEnabled: map['soundEnabled'] as bool? ?? true,
  readAloudEnabled: map['readAloudEnabled'] as bool? ?? false,
  bookWrongs: map['bookWrongs'] as bool? ?? true,
  photoCheckAgreed: map['photoCheckAgreed'] as bool? ?? false,
  pinFailCount: map['pinFailCount'] as int? ?? 0,
  pinLockedUntil: map['pinLockedUntil'] == null
      ? null
      : DateTime.parse(map['pinLockedUntil'] as String),
  createdAt: DateTime.parse(map['createdAt'] as String),
  updatedAt: DateTime.parse(map['updatedAt'] as String),
);

Attempt _attemptFromMap(Map map) => Attempt(
  id: map['id'] as String,
  learnerId: map['learnerId'] as String,
  trickId: map['trickId'] as String,
  prompt: map['prompt'] as String,
  userAnswer: map['userAnswer'] as String,
  correctAnswer: map['correctAnswer'] as String,
  correct: map['correct'] as bool,
  failedStep: map['failedStep'] as int?,
  mode: map['mode'] as String,
  createdAt: DateTime.parse(map['createdAt'] as String),
);

Map<String, dynamic> _wrongToMap(WrongItem item) => {
  'id': item.id,
  'learnerId': item.learnerId,
  'attemptId': item.attemptId,
  'trickId': item.trickId,
  'prompt': item.prompt,
  'userAnswer': item.userAnswer,
  'correctAnswer': item.correctAnswer,
  'failedStep': item.failedStep,
  'stepsJson': item.stepsJson,
  'reviewedOk': item.reviewedOk,
  'practiceType': item.practiceType,
  'practiceId': item.practiceId,
  'createdAt': item.createdAt.toUtc().toIso8601String(),
  'updatedAt': item.updatedAt.toUtc().toIso8601String(),
};

WrongItem _wrongFromMap(Map map) => WrongItem(
  id: map['id'] as String,
  learnerId: map['learnerId'] as String,
  attemptId: map['attemptId'] as String,
  trickId: map['trickId'] as String,
  prompt: map['prompt'] as String,
  userAnswer: map['userAnswer'] as String,
  correctAnswer: map['correctAnswer'] as String,
  failedStep: map['failedStep'] as int?,
  stepsJson: map['stepsJson'] as String? ?? '[]',
  reviewedOk: map['reviewedOk'] as bool? ?? false,
  practiceType: map['practiceType'] as String? ?? '',
  practiceId: map['practiceId'] as String? ?? '',
  createdAt: DateTime.parse(map['createdAt'] as String),
  updatedAt: DateTime.parse(map['updatedAt'] as String),
);

Mastery _masteryFromMap(Map map) => Mastery(
  learnerId: map['learnerId'] as String,
  trickId: map['trickId'] as String,
  rate: (map['rate'] as num?)?.toDouble() ?? 0,
  mastered: map['mastered'] as bool? ?? false,
  masteredAt: map['masteredAt'] == null
      ? null
      : DateTime.parse(map['masteredAt'] as String),
  masteredOn: map['masteredOn'] as String?,
  consecutive: map['consecutive'] as int? ?? 0,
  review3Done: map['review3Done'] as bool? ?? false,
  review14Done: map['review14Done'] as bool? ?? false,
  createdAt: DateTime.parse(map['createdAt'] as String),
  updatedAt: DateTime.parse(map['updatedAt'] as String),
);

Assignment _assignmentFromMap(Map map) => Assignment(
  id: map['id'] as String,
  learnerId: map['learnerId'] as String,
  localDate: map['localDate'] as String,
  kind: map['kind'] as String,
  trickId: map['trickId'] as String?,
  speedConfig: map['speedConfig'] as String?,
  status: map['status'] as String,
  createdAt: DateTime.parse(map['createdAt'] as String),
  updatedAt: DateTime.parse(map['updatedAt'] as String),
);
