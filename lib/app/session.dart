import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../domain/catalog.dart';
import '../domain/core.dart';
import '../domain/digit_drill.dart';
import '../domain/engine.dart';
import '../domain/machines.dart';
import '../domain/store.dart';
import '../domain/training_record.dart';
import '../l10n/copy.dart';
import '../l10n/trick_zh.dart';
import 'play_billing.dart';
import 'restore_credentials.dart';
import 'voice.dart';

class AppClock {
  DateTime now() => DateTime.now();
  String get today => formatYmd(now().toLocal());
  String get week => weekKey(now().toLocal());
}

class AppController extends ChangeNotifier {
  AppController({
    required this.store,
    required this.catalog,
    AppClock? clock,
    VoiceCue? voice,
  }) : clock = clock ?? AppClock(),
       voice = voice ?? VoiceCue();

  final AppStore store;
  final Catalog catalog;
  final AppClock clock;
  final VoiceCue voice;

  bool ready = false;
  String? bootError;
  bool childMode = false;
  String? activeLearnerId;
  DeviceSettings settings = DeviceSettings.fresh();
  Copy get copy =>
      Copy(interfaceLanguageCode(PlatformDispatcher.instance.locale));
  List<Learner> learners = [];
  Map<String, SpeedConfig> speedSetups = {};
  Map<String, PracticeLevel> practiceLevels = {};
  SessionSnapshot? snapshot;
  DailyPracticeTally _finishedDaily = const DailyPracticeTally();
  int _dailyStars = 0;
  String? _finishedDailyLearnerId;
  String _finishedDailyOn = '';
  String? banner;
  List<TrainingDay> trainingDays = const [];
  bool trainingReady = false;
  PlayBilling? playBillingClient;
  Future<void>? _playBillingOpen;

  Learner? learnerById(String? id) {
    if (id == null) return null;
    for (final learner in learners) {
      if (learner.id == id) return learner;
    }
    return null;
  }

  Learner? get active => learnerById(activeLearnerId);

  /// Finished daily rounds cached for the active learner, plus today's open round.
  DailyPracticeTally get todayDaily {
    final learner = active;
    final today = clock.today;
    final finished =
        learner != null &&
            _finishedDailyLearnerId == learner.id &&
            _finishedDailyOn == today
        ? _finishedDaily
        : const DailyPracticeTally();
    if (learner == null) return finished;
    final open = openDailyPractice(snapshot, learner.grade, today);
    if (open == null) return finished;
    return finished.add(open);
  }

  /// Best star rating among today's finished daily rounds for the active learner.
  int get todayDailyStars {
    final learner = active;
    final today = clock.today;
    if (learner == null ||
        _finishedDailyLearnerId != learner.id ||
        _finishedDailyOn != today) {
      return 0;
    }
    return _dailyStars;
  }

  bool get playBilling => playBillingSupported;

  /// In-memory only. Dies when the process exits; Hive still stores the
  /// Play subscription from the last successful query.
  bool sessionVip = false;

  /// Handwriting stays closed until this Play subscription is active.
  bool get vipOpen => sessionVip || settings.subscriptionActive;

  bool get errorTrainingOpen => errorTrainingAllowed(
    signedIn: settings.signedIn,
    subscribed: vipOpen,
    playBilling: playBilling,
  );

  void grantSessionVip() {
    if (sessionVip) return;
    sessionVip = true;
    notifyListeners();
  }

  /// Asks Play which subscription is still active. Runs after the first frame.
  Future<void> openPlayBilling() {
    if (!playBilling) return Future<void>.value();
    return _playBillingOpen ??= _openPlayBilling();
  }

  /// Queries Play for past purchases and writes
  /// [DeviceSettings.subscriptionActive]. A new device with the same
  /// Play account picks the membership up here. Subscribe runs this
  /// first so an already-owned plan does not buy again.
  Future<void> restorePlaySubscription() async {
    if (!playBilling) return;
    await openPlayBilling();
    await playBillingClient?.refresh();
  }

  Future<void> _openPlayBilling() async {
    final client = PlayBilling(setPlaySubscription, notifyListeners);
    playBillingClient = client;
    try {
      await client.start();
    } catch (_) {
      client.notice = PlayBillingNotice.failed;
    }
    notifyListeners();
  }

  Future<void> setPlaySubscription(bool active) async {
    if (settings.subscriptionActive == active) return;
    settings = settings.copyWith(
      subscriptionActive: active,
      updatedAt: clock.now().toUtc(),
    );
    await store.saveSettings(settings);
    notifyListeners();
  }

  void _session() {
    store.setSession(childMode: childMode, learnerId: activeLearnerId);
  }

  /// The practice home for someone who is already signed in.
  String homeLocation() => '/child';

  String openLocation() {
    if (!ready || bootError != null) return '/loading';
    if (!settings.signedIn) return '/sign-in';
    return homeLocation();
  }

  bool _routeOpen(String loc, List<String> prefixes) {
    const account = ['/sign-in', '/terms', '/settings/privacy'];
    if (account.contains(loc)) return true;
    return prefixes.any(
      (prefix) => loc == prefix || loc.startsWith('$prefix/'),
    );
  }

  String? redirect(String loc) {
    if (!ready || bootError != null) {
      return loc == '/loading' ? null : '/loading';
    }
    if (!settings.signedIn) {
      const account = ['/sign-in', '/terms', '/settings/privacy'];
      return account.contains(loc) ? null : '/sign-in';
    }
    const childOk = [
      '/child',
      '/tricks',
      '/practice',
      '/speed',
      '/review',
      '/photo-grade',
      '/subscribe',
      '/training',
      '/prefs',
      '/report',
      '/export',
      '/learner/new',
      '/learner/edit',
      '/account',
      '/about',
      '/family',
    ];
    if (learners.isEmpty) {
      const open = [
        '/child',
        '/tricks',
        '/report',
        '/prefs',
        '/learner/new',
        '/settings',
        '/account',
        '/about',
        '/family',
        '/subscribe',
      ];
      return _routeOpen(loc, open) ? null : '/child';
    }
    if (childMode) {
      return _routeOpen(loc, childOk) ? null : '/child';
    }
    if (loc == '/adult' || loc == '/loading') return '/child';
    return null;
  }

  Future<void> boot() async {
    bootError = null;
    try {
      settings = await store.readSettings();
      // Streak rolls need adult access across every learner.
      childMode = false;
      activeLearnerId = settings.activeLearnerId;
      _session();
      learners = await store.readLearners();
      if (activeLearnerId == null && learners.isNotEmpty) {
        activeLearnerId = learners.first.id;
      }
      if (learners.every((learner) => learner.id != activeLearnerId)) {
        activeLearnerId = learners.isEmpty ? null : learners.first.id;
      }
      await _loadSpeedSetups();
      await _loadPracticeLevels();
      await _roll();
      // Enter the child session once, then load the open round a single time.
      if (activeLearnerId != null) {
        childMode = true;
        _session();
      }
      await refreshSnapshot();
      await _refreshFinishedDaily();
      ready = true;
    } catch (_) {
      bootError = copy.couldNotSave;
      ready = true;
    }
    notifyListeners();
  }

  Future<void> _loadSpeedSetups() async {
    final next = <String, SpeedConfig>{};
    for (final learner in learners) {
      final saved = await store.readSpeedSetup(learner.id);
      if (saved != null) next[learner.id] = saved;
    }
    speedSetups = next;
  }

  Future<void> _loadPracticeLevels() async {
    final next = <String, PracticeLevel>{};
    for (final learner in learners) {
      for (final track in const ['daily', 'speed']) {
        final saved = await store.readPracticeLevel(learner.id, track);
        if (saved.level != 0 ||
            saved.perfectStreak != 0 ||
            saved.lowStreak != 0) {
          next['${learner.id}:$track'] = saved;
        }
      }
    }
    practiceLevels = next;
  }

  PracticeLevel practiceLevelFor(String learnerId, String track) {
    return practiceLevels['$learnerId:$track'] ?? const PracticeLevel();
  }

  /// Saves the level the next daily or speed round should start at.
  Future<void> advancePracticeLevel(SpeedView done) async {
    final track = practiceLevelTrack(done.recordType);
    if (track == null) return;
    final next = practiceLevelFor(
      done.learnerId,
      track,
    ).afterRound(correct: done.correct, answered: done.answered);
    practiceLevels = {...practiceLevels, '${done.learnerId}:$track': next};
    try {
      await store.savePracticeLevel(done.learnerId, track, next);
      banner = null;
    } catch (_) {
      banner = copy.couldNotSave;
    }
  }

  /// The speed card for this child. A first visit uses the grade default.
  SpeedConfig speedConfigFor(Learner learner) {
    return speedSetupFor(speedSetups[learner.id], learner.grade);
  }

  /// Keeps the speed setup on this device so the next open restores it.
  Future<void> rememberSpeedConfig(String learnerId, SpeedConfig config) async {
    final grade = learnerById(learnerId)?.grade ?? '1';
    final next = speedSetupFor(config, grade);
    speedSetups = {...speedSetups, learnerId: next};
    try {
      await store.saveSpeedSetup(learnerId, next);
      banner = null;
    } catch (_) {
      banner = copy.couldNotSave;
    }
    notifyListeners();
  }

  Future<void> _roll() async {
    final today = clock.today;
    final week = clock.week;
    final updates = <Learner>[];
    await Future.wait([
      for (final learner in [...learners])
        () async {
          final rolled = rollStreak(
            count: learner.streakCount,
            lastDate: learner.lastPracticeDate,
            skipWeek: learner.streakSkipWeek,
            skipUsed: learner.streakSkipUsed,
            notice: learner.streakNotice,
            today: today,
            thisWeek: week,
          );
          if (rolled.changed) {
            final next = learner.copyWith(
              streakCount: rolled.count,
              lastPracticeDate: rolled.lastDate,
              clearLastDate: rolled.lastDate == null,
              streakSkipWeek: rolled.skipWeek,
              streakSkipUsed: rolled.skipUsed,
              streakNotice: rolled.notice,
              clearNotice: rolled.notice == null,
              updatedAt: clock.now().toUtc(),
            );
            await store.saveLearner(next);
            updates.add(next);
          }
          final snap = await store.snapshot(learner.id);
          if (snap != null && snap.localDate != today) {
            await store.clearSnapshot(learner.id);
          }
        }(),
    ]);
    for (final next in updates) {
      _replace(next);
    }
  }

  void _replace(Learner learner) {
    var found = false;
    learners = [
      for (final item in learners)
        if (item.id == learner.id)
          () {
            found = true;
            return learner;
          }()
        else
          item,
    ];
    if (!found) learners = [...learners, learner];
  }

  Future<void> refreshSnapshot() async {
    final id = activeLearnerId;
    snapshot = id == null ? null : await store.snapshot(id);
  }

  Future<void> _refreshFinishedDaily() async {
    final today = clock.today;
    final learner = active;
    if (learner == null) {
      _finishedDaily = const DailyPracticeTally();
      _dailyStars = 0;
      _finishedDailyLearnerId = null;
      _finishedDailyOn = today;
      return;
    }
    final rounds = await store.speeds(learner.id);
    _finishedDaily = tallyDailyPractice(
      rounds: rounds,
      grade: learner.grade,
      today: today,
    );
    _dailyStars = bestDailyStars(
      rounds: rounds,
      grade: learner.grade,
      today: today,
    );
    _finishedDailyLearnerId = learner.id;
    _finishedDailyOn = today;
  }

  String _nextName({required bool guest}) {
    final stem = guest ? copy.guest : copy.learnerStem;
    final taken = learners.map((learner) => learner.displayName).toSet();
    if (!taken.contains(stem)) return stem;
    var n = 2;
    while (taken.contains('$stem $n')) {
      n += 1;
    }
    return '$stem $n';
  }

  Future<String?> createLearner({
    required String name,
    required String grade,
    String? avatar,
    bool guest = false,
  }) async {
    grade = canonicalGrade(grade);
    if (!grades.contains(grade)) return copy.chooseGrade;
    final provider = settings.accountProvider;
    final capped =
        provider == 'guest' || provider == 'google' || provider == 'apple';
    if (capped && learners.length >= learnerCapFor(settings)) {
      return copy.learnerLimitMessage(provider);
    }
    if (!capped && learners.isNotEmpty && !settings.extraLearnersUnlocked) {
      return copy.anotherLearner;
    }
    final trimmed = name.trim();
    final display = trimmed.isEmpty
        ? _nextName(guest: guest)
        : trimmed.substring(0, min(60, trimmed.length));
    final now = clock.now().toUtc();
    final learner = Learner(
      id: newId(),
      displayName: display,
      grade: grade,
      avatar: avatarIdFor(avatar, '${learners.length}-${display.hashCode}'),
      isGuest: guest,
      streakCount: 0,
      lastPracticeDate: null,
      streakSkipWeek: clock.week,
      streakSkipUsed: false,
      favorites: const [],
      seenLessons: const {},
      streakNotice: null,
      createdAt: now,
      updatedAt: now,
    );
    final wasChild = childMode;
    final previousId = activeLearnerId;
    if (wasChild) {
      store.setSession(childMode: false, learnerId: null);
    }
    try {
      await store.saveLearner(learner);
      _replace(learner);
      activeLearnerId = learner.id;
      settings = settings.copyWith(activeLearnerId: learner.id, updatedAt: now);
      await store.saveSettings(settings);
      if (wasChild) {
        store.setSession(childMode: true, learnerId: learner.id);
      }
      banner = null;
      notifyListeners();
      return null;
    } catch (_) {
      if (wasChild) {
        activeLearnerId = previousId;
        store.setSession(childMode: true, learnerId: previousId);
      }
      banner = copy.couldNotSave;
      notifyListeners();
      return banner;
    }
  }

  /// Updates a child's name, picture, and grade. Other progress stays.
  Future<String?> updateLearner({
    required String id,
    required String name,
    required String grade,
    String? avatar,
  }) async {
    final current = learnerById(id);
    if (current == null) return copy.couldNotSave;
    grade = canonicalGrade(grade);
    if (!grades.contains(grade)) return copy.chooseGrade;
    final trimmed = name.trim();
    final display = trimmed.isEmpty
        ? current.displayName
        : trimmed.substring(0, min(60, trimmed.length));
    final next = current.copyWith(
      displayName: display,
      grade: grade,
      avatar: avatarIdFor(avatar ?? current.avatar, id),
      updatedAt: clock.now().toUtc(),
    );
    final wasChild = childMode;
    final previousId = activeLearnerId;
    if (wasChild) {
      store.setSession(childMode: false, learnerId: null);
    }
    try {
      await store.saveLearner(next);
      _replace(next);
      if (wasChild) {
        store.setSession(childMode: true, learnerId: previousId);
      }
      if (previousId == id) {
        await refreshSnapshot();
        await _refreshFinishedDaily();
      }
      banner = null;
      notifyListeners();
      return null;
    } catch (_) {
      if (wasChild) {
        store.setSession(childMode: true, learnerId: previousId);
      }
      banner = copy.couldNotSave;
      notifyListeners();
      return banner;
    }
  }

  Future<void> enterChild(String id) async {
    activeLearnerId = id;
    childMode = true;
    _session();
    settings = settings.copyWith(
      activeLearnerId: id,
      updatedAt: clock.now().toUtc(),
    );
    try {
      await store.saveSettings(settings);
      await refreshSnapshot();
      await _refreshFinishedDaily();
      banner = null;
    } catch (_) {
      banner = copy.couldNotSave;
    }
    notifyListeners();
  }

  /// Last 7 days for every child. The store allows one child id while a
  /// child session is open, so this reads as the parent and then restores it.
  Future<List<({String id, String name, WeeklyReport report})>>
  familyReports() async {
    final wasChild = childMode;
    final previous = activeLearnerId;
    if (wasChild) {
      store.setSession(childMode: false, learnerId: null);
    }
    try {
      final rows = <({String id, String name, WeeklyReport report})>[];
      for (final learner in learners) {
        final attempts = await store.attempts(learner.id);
        final rounds = await store.speeds(learner.id);
        final mastery = await store.masteries(learner.id);
        rows.add((
          id: learner.id,
          name: learner.displayName,
          report: buildWeeklyReport(
            today: clock.today,
            attempts: attempts,
            rounds: rounds,
            mastery: mastery,
          ),
        ));
      }
      return rows;
    } finally {
      store.setSession(childMode: wasChild, learnerId: previous);
    }
  }

  /// Week and month totals for every child. Reads as the parent, then restores
  /// the child session.
  Future<
    List<
      ({
        String id,
        String name,
        String grade,
        String avatar,
        WeeklyReport week,
        WeeklyReport month,
      })
    >
  >
  familyTrainingReports() async {
    final wasChild = childMode;
    final previous = activeLearnerId;
    if (wasChild) {
      store.setSession(childMode: false, learnerId: null);
    }
    try {
      final rows =
          <
            ({
              String id,
              String name,
              String grade,
              String avatar,
              WeeklyReport week,
              WeeklyReport month,
            })
          >[];
      for (final learner in learners) {
        final attempts = await store.attempts(learner.id);
        final rounds = await store.speeds(learner.id);
        final mastery = await store.masteries(learner.id);
        WeeklyReport span(int days) {
          return buildWeeklyReport(
            today: clock.today,
            attempts: attempts,
            rounds: rounds,
            mastery: mastery,
            spanDays: days,
          );
        }

        rows.add((
          id: learner.id,
          name: learner.displayName,
          grade: learner.grade,
          avatar: learner.avatar,
          week: span(7),
          month: span(keptRecordDays),
        ));
      }
      return rows;
    } finally {
      store.setSession(childMode: wasChild, learnerId: previous);
    }
  }

  /// Finished practice and the parent note for every child. Reads as the
  /// parent, then restores the child session.
  Future<
    List<
      ({
        String id,
        String name,
        String grade,
        String avatar,
        int streak,
        List<TrainingPractice> practices,
        String note,
      })
    >
  >
  learningSources() async {
    final wasChild = childMode;
    final previous = activeLearnerId;
    if (wasChild) {
      store.setSession(childMode: false, learnerId: null);
    }
    try {
      final rows =
          <
            ({
              String id,
              String name,
              String grade,
              String avatar,
              int streak,
              List<TrainingPractice> practices,
              String note,
            })
          >[];
      for (final learner in learners) {
        rows.add((
          id: learner.id,
          name: learner.displayName,
          grade: learner.grade,
          avatar: learner.avatar,
          streak: learner.streakCount,
          practices: await store.readTraining(learner.id, clock.now()),
          note: await store.readReportNote(learner.id),
        ));
      }
      return rows;
    } finally {
      store.setSession(childMode: wasChild, learnerId: previous);
    }
  }

  Future<void> saveReportNote(String learnerId, String note) async {
    final wasChild = childMode;
    final previous = activeLearnerId;
    if (wasChild && previous != learnerId) {
      store.setSession(childMode: false, learnerId: null);
    }
    try {
      await store.saveReportNote(learnerId, note);
    } finally {
      if (wasChild && previous != learnerId) {
        store.setSession(childMode: wasChild, learnerId: previous);
      }
    }
  }

  Future<bool> submitPin(String pin, {String? again}) async {
    final now = clock.now();
    if (!looksLikePin(pin)) return false;
    if (settings.parentPinHash == null) {
      if (pin != again) return false;
      final salt = newSalt();
      settings = settings.copyWith(
        parentPinHash: hashPin(pin, salt),
        pinSalt: salt,
        pinFailCount: 0,
        clearLock: true,
        updatedAt: now.toUtc(),
      );
      await store.saveSettings(settings);
      notifyListeners();
      return true;
    }
    final verdict = checkPin(settings, pin, now);
    settings = verdict.settings.copyWith(updatedAt: now.toUtc());
    await store.saveSettings(settings);
    notifyListeners();
    return verdict.ok;
  }

  Future<String?> createAccount({
    required String email,
    required String password,
    required String again,
  }) async {
    final normalized = email.trim().toLowerCase();
    final emailError = accountEmailError(normalized);
    if (emailError != null) return copy.enterEmail;
    final passwordError = newPasswordError(password, again);
    if (passwordError != null) {
      return password.length < 8
          ? copy.passwordTooShort
          : copy.passwordsDoNotMatch;
    }
    if (settings.accountEmail != null) return copy.deviceHasAccount;
    final salt = newSalt();
    settings = settings.copyWith(
      accountEmail: normalized,
      accountPasswordHash: hashPin(password, salt),
      accountSalt: salt,
      signedIn: true,
      updatedAt: clock.now().toUtc(),
    );
    try {
      await store.saveSettings(settings);
      banner = null;
    } catch (_) {
      banner = copy.couldNotSave;
      notifyListeners();
      return banner;
    }
    notifyListeners();
    return null;
  }

  Future<String?> signIn({
    required String email,
    required String password,
  }) async {
    final normalized = email.trim().toLowerCase();
    final emailError = accountEmailError(normalized);
    if (emailError != null) return copy.enterEmail;
    if (settings.accountEmail == null) return copy.createAccountFirst;
    if (normalized != settings.accountEmail) return copy.emailNotOnDevice;
    if (settings.accountSalt == null ||
        hashPin(password, settings.accountSalt!) !=
            settings.accountPasswordHash) {
      return copy.passwordMismatch;
    }
    settings = settings.copyWith(
      signedIn: true,
      updatedAt: clock.now().toUtc(),
    );
    await store.saveSettings(settings);
    notifyListeners();
    return null;
  }

  Future<void> signOut() async {
    if (!settings.signedIn) return;
    final google = settings.accountProvider == 'google';
    settings = settings.copyWith(
      signedIn: false,
      updatedAt: clock.now().toUtc(),
    );
    await store.saveSettings(settings);
    notifyListeners();
    if (google) await clearGoogleRestore();
  }

  /// Records a Google or Apple identity on this device. The password fields
  /// are cleared so an older email account cannot sit beside the new sign-in.
  ///
  /// A local guest may upgrade to Google or Apple in place. After sign-out,
  /// another Google or Apple account can take this device. Children and
  /// practice stay; only the parent identity fields change.
  Future<String?> signInWithIdentity({
    required String provider,
    required String subject,
    String? email,
    String? name,
  }) async {
    if (provider != 'google' && provider != 'apple' && provider != 'guest') {
      return copy.signInUnavailable;
    }
    if (subject.isEmpty) return copy.signInFailed;
    final existing = settings.accountSubject;
    final hasAccount = existing != null || settings.accountEmail != null;
    final upgradingGuest =
        settings.accountProvider == 'guest' &&
        (provider == 'google' || provider == 'apple');
    final switchingAfterSignOut = !settings.signedIn;
    if (hasAccount &&
        existing != subject &&
        !upgradingGuest &&
        !switchingAfterSignOut) {
      return copy.accountAlreadyOnDevice;
    }
    final replacing = hasAccount && existing != subject;
    final trimmedEmail = email?.trim();
    final trimmedName = name?.trim();
    final nextEmail = trimmedEmail == null || trimmedEmail.isEmpty
        ? (replacing ? null : settings.accountEmail)
        : trimmedEmail;
    final nextName = trimmedName == null || trimmedName.isEmpty
        ? (replacing ? null : settings.accountName)
        : trimmedName;
    settings = settings.copyWith(
      accountProvider: provider,
      accountSubject: subject,
      accountEmail: nextEmail,
      clearAccountEmail: nextEmail == null,
      accountName: nextName,
      clearAccountName: nextName == null,
      clearAvatar: replacing,
      clearPassword: true,
      signedIn: true,
      updatedAt: clock.now().toUtc(),
    );
    try {
      await store.saveSettings(settings);
      banner = null;
    } catch (_) {
      banner = copy.couldNotSave;
      notifyListeners();
      return banner;
    }
    notifyListeners();
    if (provider == 'google') {
      unawaited(
        rememberGoogleRestore(
          subject: subject,
          name: settings.accountName,
          email: settings.accountEmail,
        ),
      );
      unawaited(restorePlaySubscription());
    }
    return null;
  }

  /// A guest identity never leaves this device. Signing in again keeps that
  /// same account, including its name and children. After a parent signs
  /// out, guest play can start again on this device.
  Future<String?> signInAsGuest() async {
    final existing = settings.accountSubject;
    final returning =
        settings.accountProvider == 'guest' &&
        existing != null &&
        existing.isNotEmpty;
    if (settings.signedIn && !returning && existing != null) {
      return copy.accountAlreadyOnDevice;
    }
    return signInWithIdentity(
      provider: 'guest',
      subject: returning ? existing : newId(),
      name: returning ? settings.accountName : copy.localGuest,
    );
  }

  /// Replaces a code that was already checked. A mismatched repeat keeps the old code.
  Future<bool> setNewPin(String pin, String? again) async {
    if (!looksLikePin(pin) || pin != again) return false;
    settings = settings.copyWith(clearPin: true);
    return submitPin(pin, again: again);
  }

  Future<bool> leaveChild(String pin, {String? again}) async {
    final ok = await submitPin(pin, again: again);
    if (!ok) return false;
    childMode = false;
    _session();
    learners = await store.readLearners();
    notifyListeners();
    return true;
  }

  /// Deletes the parent account and everything stored with it on this device.
  ///
  /// When no parent code exists yet, [pin] is not required — a confirm dialog
  /// is enough. Guests never get an account password; inventing a code just to
  /// wipe would leave them stuck looking for one that was never shown.
  Future<bool> deleteAccount({String? pin, String? again}) =>
      wipeAll(pin: pin, again: again);

  Future<bool> wipeAll({String? pin, String? again}) async {
    if (childMode) return false;
    if (settings.parentPinHash != null) {
      if (pin == null) return false;
      final ok = await submitPin(pin, again: again);
      if (!ok) return false;
    }
    await clearGoogleRestore();
    await store.wipe();
    settings = await store.readSettings();
    learners = [];
    speedSetups = {};
    practiceLevels = {};
    snapshot = null;
    _finishedDaily = const DailyPracticeTally();
    _dailyStars = 0;
    _finishedDailyLearnerId = null;
    _finishedDailyOn = '';
    activeLearnerId = null;
    childMode = false;
    trainingDays = const [];
    trainingReady = true;
    _session();
    notifyListeners();
    return true;
  }

  /// Deletes every child's practice, mistakes, and streaks. Profiles and the
  /// account stay.
  Future<void> clearLearningRecords() async {
    final wasChild = childMode;
    final previous = activeLearnerId;
    if (wasChild) {
      childMode = false;
      _session();
    }
    try {
      await store.clearLearningRecords();
      practiceLevels = {};
      learners = await store.readLearners();
    } finally {
      if (wasChild) {
        childMode = true;
        activeLearnerId = previous;
        _session();
      }
    }
    await refreshSnapshot();
    await _refreshFinishedDaily();
    await refreshTraining();
  }

  Future<bool> removeLearner(String id, String pin, {String? again}) async {
    final ok = await submitPin(pin, again: again);
    if (!ok) return false;
    final wasChild = childMode;
    childMode = false;
    _session();
    final removed = await _dropLearner(id);
    if (!removed && wasChild) {
      childMode = true;
      _session();
    }
    return removed;
  }

  /// Deletes a child while the parent session is already open.
  Future<bool> deleteLearnerNow(String id) async {
    if (childMode) return false;
    return _dropLearner(id);
  }

  Future<bool> _dropLearner(String id) async {
    try {
      await store.deleteLearner(id);
    } catch (_) {
      return false;
    }
    learners = await store.readLearners();
    speedSetups.remove(id);
    practiceLevels.remove('$id:daily');
    practiceLevels.remove('$id:speed');
    if (learners.every((learner) => learner.id != activeLearnerId)) {
      activeLearnerId = learners.isEmpty ? null : learners.first.id;
    }
    _session();
    settings = await store.readSettings();
    await _refreshFinishedDaily();
    notifyListeners();
    return true;
  }

  Future<void> updateSettings(DeviceSettings next) async {
    settings = next.copyWith(updatedAt: clock.now().toUtc());
    try {
      await store.saveSettings(settings);
      banner = null;
    } catch (_) {
      banner = copy.couldNotSave;
    }
    notifyListeners();
  }

  Future<void> toggleFavorite(String learnerId, String trickId) async {
    final learner = learnerById(learnerId);
    if (learner == null) return;
    final next = [...learner.favorites];
    if (next.contains(trickId)) {
      next.remove(trickId);
    } else {
      next.add(trickId);
    }
    await _saveLearner(learner.copyWith(favorites: next));
  }

  Future<void> markLessonSeen(String learnerId, String trickId) async {
    final learner = learnerById(learnerId);
    if (learner == null) return;
    final seen = {...learner.seenLessons, trickId: clock.today};
    await _saveLearner(learner.copyWith(seenLessons: seen));
  }

  Future<void> _saveLearner(Learner learner) async {
    try {
      final next = learner.copyWith(updatedAt: clock.now().toUtc());
      await store.saveLearner(next);
      _replace(next);
      banner = null;
    } catch (_) {
      banner = copy.couldNotSave;
    }
    notifyListeners();
  }

  Future<List<Problem>> dueReviews(String learnerId, String trickId) async {
    final items = await store.masteries(learnerId);
    final today = clock.today;
    final reviews = <Problem>[];
    for (final item in items) {
      if (item.trickId != trickId) continue;
      if (reviewIsDue(
        masteredOn: item.masteredOn,
        offsetDays: 3,
        today: today,
        done: item.review3Done,
      )) {
        reviews.add(
          generateTrick(
            trickId,
            standard: true,
            rng: Random(),
            guided: true,
            review: true,
            reviewSlot: 3,
          ),
        );
      }
      if (reviewIsDue(
        masteredOn: item.masteredOn,
        offsetDays: 14,
        today: today,
        done: item.review14Done,
      )) {
        reviews.add(
          generateTrick(
            trickId,
            standard: true,
            rng: Random(),
            guided: true,
            review: true,
            reviewSlot: 14,
          ),
        );
      }
    }
    return reviews;
  }

  Future<void> rememberSnapshot(SessionSnapshot value) async {
    try {
      await store.saveSnapshot(value);
      if (value.learnerId == activeLearnerId) snapshot = value;
      banner = null;
    } catch (_) {
      banner = copy.couldNotSave;
      notifyListeners();
    }
  }

  Future<void> recordAttempt(AttemptDraft draft) async {
    final learner = active;
    if (learner == null) return;
    final now = clock.now().toUtc();
    final id = newId();
    await store.putAttempt(
      Attempt(
        id: id,
        learnerId: learner.id,
        trickId: draft.trickId,
        prompt: draft.prompt,
        userAnswer: draft.userAnswer,
        correctAnswer: draft.correctAnswer,
        correct: draft.correct,
        failedStep: draft.failedStep,
        mode: draft.mode,
        createdAt: now,
      ),
    );
    if (!draft.correct && draft.bookWrong) {
      await store.putWrong(
        WrongItem(
          id: newId(),
          learnerId: learner.id,
          attemptId: id,
          trickId: draft.trickId,
          prompt: draft.prompt,
          userAnswer: draft.userAnswer,
          correctAnswer: draft.correctAnswer,
          failedStep: draft.failedStep,
          stepsJson: jsonEncode(
            draft.steps.map((step) => step.toJson()).toList(),
          ),
          reviewedOk: false,
          createdAt: now,
          updatedAt: now,
        ),
      );
    }
    if (draft.repairWrongId != null) {
      final wrongs = await store.wrongs(learner.id, now: clock.now());
      for (final item in wrongs) {
        if (item.id == draft.repairWrongId) {
          await store.saveWrong(
            item.copyWith(reviewedOk: true, updatedAt: now),
          );
        }
      }
    }
    if (draft.mode == 'final') {
      await _mastery(learner, draft, id, now);
    } else if (draft.reviewSlot != null) {
      await _markReview(learner.id, draft.trickId, draft.reviewSlot!, now);
    }
  }

  Future<void> _mastery(
    Learner learner,
    AttemptDraft draft,
    String attemptId,
    DateTime now,
  ) async {
    final previous = await store.mastery(learner.id, draft.trickId);
    final history = (await store.attempts(learner.id))
        .where(
          (attempt) =>
              attempt.trickId == draft.trickId &&
              attempt.mode == 'final' &&
              attempt.id != attemptId,
        )
        .map((attempt) => attempt.correct)
        .toList();
    final score = scoreFinals(
      history,
      latestCorrect: draft.correct,
      previousConsecutive: previous?.consecutive ?? 0,
    );
    final became = score.mastered && (previous == null || !previous.mastered);
    await store.saveMastery(
      Mastery(
        learnerId: learner.id,
        trickId: draft.trickId,
        rate: score.rate,
        mastered: score.mastered,
        masteredAt: score.mastered
            ? (previous?.masteredAt ?? now)
            : previous?.masteredAt,
        masteredOn: score.mastered
            ? (previous?.masteredOn ?? clock.today)
            : previous?.masteredOn,
        consecutive: score.consecutive,
        review3Done: previous?.review3Done ?? false,
        review14Done: previous?.review14Done ?? false,
        createdAt: previous?.createdAt ?? now,
        updatedAt: now,
      ),
    );
    if (draft.reviewSlot != null) {
      await _markReview(learner.id, draft.trickId, draft.reviewSlot!, now);
    }
    if (became) {
      final trick = catalog.byId(draft.trickId);
      await store.saveCertificate(
        Certificate(
          id: newId(),
          learnerId: learner.id,
          kind: 'trick',
          trickId: draft.trickId,
          speedRoundId: null,
          title: copy.masteredTitle(
            trick == null
                ? copy.pick('一个技巧', 'a trick')
                : localizeTrick(trick, copy).title,
          ),
          issuedAt: now,
        ),
      );
    }
  }

  Future<void> _markReview(
    String learnerId,
    String trickId,
    int slot,
    DateTime now,
  ) async {
    final current = await store.mastery(learnerId, trickId);
    if (current == null) return;
    await store.saveMastery(
      Mastery(
        learnerId: current.learnerId,
        trickId: current.trickId,
        rate: current.rate,
        mastered: current.mastered,
        masteredAt: current.masteredAt,
        masteredOn: current.masteredOn,
        consecutive: current.consecutive,
        review3Done: slot == 3 ? true : current.review3Done,
        review14Done: slot == 14 ? true : current.review14Done,
        createdAt: current.createdAt,
        updatedAt: now,
      ),
    );
  }

  Future<void> finishRound(String learnerId) async {
    final learner = learnerById(learnerId);
    if (learner == null) return;
    final rolled = completeStreak(
      count: learner.streakCount,
      lastDate: learner.lastPracticeDate,
      skipWeek: learner.streakSkipWeek,
      skipUsed: learner.streakSkipUsed,
      today: clock.today,
      thisWeek: clock.week,
    );
    if (rolled.changed) {
      final next = learner.copyWith(
        streakCount: rolled.count,
        lastPracticeDate: rolled.lastDate,
        clearLastDate: rolled.lastDate == null,
        streakSkipWeek: rolled.skipWeek,
        streakSkipUsed: rolled.skipUsed,
        clearNotice: true,
        updatedAt: clock.now().toUtc(),
      );
      await store.saveLearner(next);
      // Child mode can only read the open child. Replacing the list from
      // that read would drop every other child from the screen.
      _replace(next);
    }
    await store.clearSnapshot(learnerId);
    if (activeLearnerId == learnerId) snapshot = null;
    if (!childMode) learners = await store.readLearners();
    notifyListeners();
  }

  Future<void> finishSpeed(SpeedView view, {required int durationMs}) async {
    final now = clock.now().toUtc();
    final round = SpeedRound(
      id: newId(),
      learnerId: view.learnerId,
      operation: view.config.operation,
      digitMin: view.config.digitMin,
      digitMax: view.config.digitMax,
      limitMode: view.config.limitMode,
      limitValue: view.config.limitValue,
      correctCount: view.correct,
      durationMs: durationMs,
      createdAt: now,
      source: view.recordType,
    );
    await store.saveSpeed(round);
    if (view.correct > view.previousBest && view.correct > 0) {
      await store.saveCertificate(
        Certificate(
          id: newId(),
          learnerId: view.learnerId,
          kind: 'speed',
          trickId: null,
          speedRoundId: round.id,
          title: copy.speedBestTitle(view.correct),
          issuedAt: now,
        ),
      );
    }
    await _refreshFinishedDaily();
    await finishRound(view.learnerId);
  }

  Future<void> bookRoundMisses(List<RoundMiss> misses) async {
    final learner = active;
    if (learner == null || misses.isEmpty) return;
    final existing = await store.wrongs(learner.id, now: clock.now());
    final seen = {
      for (final item in existing)
        '${item.prompt}\u0000${item.userAnswer}\u0000${item.correctAnswer}',
    };
    final now = clock.now().toUtc();
    for (final miss in misses) {
      final key =
          '${miss.prompt}\u0000${miss.userAnswer}\u0000${miss.correctAnswer}';
      if (!seen.add(key)) continue;
      await store.putWrong(
        WrongItem(
          id: newId(),
          learnerId: learner.id,
          attemptId: '',
          trickId: miss.trickId,
          prompt: miss.prompt,
          userAnswer: miss.userAnswer,
          correctAnswer: miss.correctAnswer,
          failedStep: miss.failedStep,
          stepsJson: jsonEncode(
            miss.steps.map((step) => step.toJson()).toList(),
          ),
          reviewedOk: false,
          createdAt: now,
          updatedAt: now,
        ),
      );
    }
  }

  Future<int> bestFor(String learnerId, SpeedConfig config) async {
    final rounds = await store.speeds(learnerId);
    return personalBest(
      rounds
          .where(
            (round) =>
                round.operation == config.operation &&
                round.limitMode == config.limitMode &&
                round.limitValue == config.limitValue,
          )
          .map((round) => round.correctCount),
    );
  }

  /// Reloads the last 30 days of finished practice for the active child.
  Future<void> refreshTraining() async {
    final learner = active;
    if (learner == null) {
      trainingDays = const [];
      trainingReady = true;
      notifyListeners();
      return;
    }
    final rows = await store.readTraining(learner.id, clock.now());
    trainingDays = groupTrainingDays(
      childId: learner.id,
      childName: learner.displayName,
      childAvatar: learner.avatar,
      practices: rows,
      now: clock.now(),
    );
    trainingReady = true;
    notifyListeners();
  }

  /// Writes one practice into the thirty-day log.
  ///
  /// [id] keeps a half-finished round on the same row when the child
  /// leaves and later continues.
  Future<void> keepTraining({
    required String learnerId,
    required String type,
    required int durationMs,
    required List<TrainingQuestion> questions,
    bool collectErrors = false,
    String? id,
  }) async {
    if (questions.isEmpty) return;
    final now = clock.now().toUtc();
    final practice = TrainingPractice(
      id: id == null || id.isEmpty ? newId() : id,
      learnerId: learnerId,
      type: type,
      questionCount: questions.length,
      correctCount: questions.where((item) => item.isCorrect).length,
      durationMs: durationMs,
      finishedAt: now,
      questionItems: questions,
    );
    await store.saveTraining(practice, now);
    if (collectErrors || settings.bookWrongs) {
      await _fileWrongAnswers(practice);
    }
    if (activeLearnerId == learnerId) await refreshTraining();
  }

  /// Puts each missed problem into the mistake book and links the practice.
  Future<void> _fileWrongAnswers(TrainingPractice practice) async {
    final misses = practice.questionItems.where((item) => !item.isCorrect);
    if (misses.isEmpty) return;
    final existing = await store.wrongs(practice.learnerId, now: clock.now());
    for (final miss in misses) {
      WrongItem? open;
      for (final item in existing) {
        if (item.practiceId.isNotEmpty) continue;
        if (item.prompt == miss.question &&
            item.userAnswer == miss.userAnswer &&
            item.correctAnswer == miss.rightAnswer) {
          open = item;
          break;
        }
      }
      if (open != null) {
        await store.saveWrong(
          open.copyWith(
            practiceType: practice.type,
            practiceId: practice.id,
            updatedAt: practice.finishedAt,
          ),
        );
        continue;
      }
      final already = existing.any(
        (item) =>
            item.practiceId == practice.id &&
            item.prompt == miss.question &&
            item.userAnswer == miss.userAnswer,
      );
      if (already) continue;
      final trickId = practice.type.startsWith('trick:')
          ? practice.type.substring(6)
          : practice.type;
      await store.putWrong(
        WrongItem(
          id: newId(),
          learnerId: practice.learnerId,
          attemptId: '',
          trickId: trickId,
          prompt: miss.question,
          userAnswer: miss.userAnswer,
          correctAnswer: miss.rightAnswer,
          failedStep: null,
          stepsJson: '[]',
          reviewedOk: false,
          createdAt: practice.finishedAt,
          updatedAt: practice.finishedAt,
          practiceType: practice.type,
          practiceId: practice.id,
        ),
      );
    }
  }

  /// Every child on this device. A child session only keeps the open child
  /// in memory, so the mistake filter reads the full list as the parent.
  Future<List<Learner>> familyLearners() async {
    final wasChild = childMode;
    final previous = activeLearnerId;
    if (wasChild) store.setSession(childMode: false, learnerId: null);
    try {
      return await store.readLearners();
    } finally {
      store.setSession(childMode: wasChild, learnerId: previous);
    }
  }

  /// Reads one child's mistakes. A child session can only open its own id,
  /// so a parent look at another child is done with the store unlocked and
  /// then the child session is put back.
  Future<List<WrongItem>> familyWrongs(String learnerId) async {
    final wasChild = childMode;
    final previous = activeLearnerId;
    if (wasChild) store.setSession(childMode: false, learnerId: null);
    try {
      return await store.wrongs(learnerId, now: clock.now());
    } finally {
      store.setSession(childMode: wasChild, learnerId: previous);
    }
  }

  Future<void> markWrongsMastered(
    List<WrongItem> items, {
    bool reviewed = true,
  }) async {
    if (items.isEmpty) return;
    final wasChild = childMode;
    final previous = activeLearnerId;
    if (wasChild) store.setSession(childMode: false, learnerId: null);
    try {
      final now = clock.now().toUtc();
      for (final item in items) {
        await store.saveWrong(
          item.copyWith(reviewedOk: reviewed, updatedAt: now),
        );
      }
    } finally {
      store.setSession(childMode: wasChild, learnerId: previous);
    }
  }

  Future<void> deleteWrongs(List<WrongItem> items) async {
    if (items.isEmpty) return;
    final wasChild = childMode;
    final previous = activeLearnerId;
    if (wasChild) store.setSession(childMode: false, learnerId: null);
    try {
      for (final item in items) {
        await store.deleteWrong(item.learnerId, item.id);
      }
    } finally {
      store.setSession(childMode: wasChild, learnerId: previous);
    }
  }

  void clearBanner() {
    banner = null;
    notifyListeners();
  }

  @override
  void dispose() {
    voice.dispose();
    super.dispose();
  }
}

void cueAnswer(AppController app, String? mark) {
  if (!app.settings.soundEnabled) return;
  if (mark != 'correct' && mark != 'wrong') return;
  unawaited(app.voice.cue(mark!));
}

/// A short click for a number key. Follows the sound-effects switch.
void cueKey(AppController app) {
  if (!app.settings.soundEnabled) return;
  unawaited(app.voice.tap());
}

class PracticeController extends ChangeNotifier {
  PracticeController(this.app);

  final AppController app;
  PracticeView? view;
  Timer? _timer;
  DateTime? _clockAt;
  int _bankedMs = 0;
  bool reportDue = false;
  bool _logged = false;

  Future<void> startLearn(String trickId) async {
    final learner = app.active;
    final trick = app.catalog.byId(trickId);
    if (learner == null || trick == null || !trick.ready) return;
    if (_gradeRank(trick.grade) > _gradeRank(learner.grade) && app.childMode) {
      return;
    }
    _logged = false;
    final mastery = await app.store.mastery(learner.id, trickId);
    final items = buildLearnRound(
      trickId: trickId,
      standard: (mastery?.consecutive ?? 0) >= 10,
      reviews: await app.dueReviews(learner.id, trickId),
      rng: Random(),
    );
    view = PracticeView.start(
      learnerId: learner.id,
      trickId: trickId,
      items: items,
      recordType: 'trick:$trickId',
    );
    _beginClock();
    await _persist();
    notifyListeners();
    final prompt = view?.current?.prompt;
    if (prompt != null && app.settings.readAloudEnabled) {
      unawaited(app.voice.speak(prompt));
    }
  }

  Future<void> startScanDrill(List<Problem> items) async {
    final learner = app.active;
    if (learner == null || items.isEmpty) return;
    _logged = false;
    view = PracticeView.start(
      learnerId: learner.id,
      trickId: items.first.trickId,
      items: items,
      recordType: 'scan',
    );
    _beginClock();
    await _persist();
    notifyListeners();
  }

  Future<void> startRepair(WrongItem item) async {
    if (!app.errorTrainingOpen) return;
    final learner = app.active;
    if (learner == null) return;
    _logged = false;
    final steps = (jsonDecode(item.stepsJson) as List)
        .map((entry) => StepAsk.fromJson(entry as Map<String, dynamic>))
        .toList();
    final problem = Problem(
      trickId: item.trickId,
      prompt: item.prompt,
      finalAnswer: item.correctAnswer,
      steps: steps.isEmpty
          ? [StepAsk(1, 'What is ${item.prompt}?', item.correctAnswer)]
          : steps,
      guided: true,
      review: true,
      repairWrongId: item.id,
    );
    view = PracticeView.start(
      learnerId: learner.id,
      trickId: item.trickId,
      items: [problem],
      repairWrongId: item.id,
      recordType: 'repair',
    );
    _beginClock();
    await _persist();
    notifyListeners();
  }

  /// Starts a repair round for every selected mistake. Each problem keeps
  /// its own wrong id, so a correct answer marks that row mastered.
  Future<void> startRepairSet(List<WrongItem> items) async {
    if (!app.errorTrainingOpen) return;
    final learner = app.active;
    if (learner == null || items.isEmpty) return;
    _logged = false;
    final seen = <String>{};
    final problems = <Problem>[];
    for (final item in items) {
      final problem = Problem(
        trickId: item.trickId.isEmpty ? 'repair' : item.trickId,
        prompt: item.prompt,
        finalAnswer: item.correctAnswer,
        steps: _repairSteps(item),
        guided: true,
        review: true,
        repairWrongId: item.id,
      );
      if (seen.add(shownQuestion(problem))) problems.add(problem);
    }
    if (problems.isEmpty) return;
    view = PracticeView.start(
      learnerId: learner.id,
      trickId: problems.first.trickId,
      items: problems,
      repairWrongId: problems.first.repairWrongId,
      recordType: 'repair',
    );
    _beginClock();
    await _persist();
    notifyListeners();
  }

  List<StepAsk> _repairSteps(WrongItem item) {
    final decoded = jsonDecode(item.stepsJson);
    if (decoded is! List || decoded.isEmpty) {
      return [StepAsk(1, 'What is ${item.prompt}?', item.correctAnswer)];
    }
    return decoded
        .map((entry) => StepAsk.fromJson(entry as Map<String, dynamic>))
        .toList();
  }

  Future<void> resume(SessionSnapshot snapshot) async {
    final decoded = jsonDecode(snapshot.payload) as Map<String, dynamic>;
    view = PracticeView.fromJson(decoded);
    _logged = false;
    _resumeClock();
    if (view!.repairWrongId != null && !app.errorTrainingOpen) {
      view = null;
      notifyListeners();
      return;
    }
    if (view!.pending != null) {
      view = practiceAdvance(view!).view;
      if (view!.phase == 'done') {
        _captureElapsed();
        view = view!.copy(elapsedMs: _bankedMs);
        reportDue = true;
        await _recordFinished(view!);
      } else {
        await _persist();
      }
    }
    notifyListeners();
  }

  void key(String key) {
    final current = view;
    if (current == null) return;
    final effect = practiceKey(current, key);
    if (identical(effect.view, current)) return;
    view = effect.view;
    notifyListeners();
    _persist();
  }

  void replaceDraft(String draft) {
    final current = view;
    if (current == null) return;
    final effect = practiceReplace(current, draft);
    if (identical(effect.view, current)) return;
    view = effect.view;
    notifyListeners();
    _persist();
  }

  Future<void> submit() async {
    final current = view;
    if (current == null) return;
    final effect = practiceSubmit(current);
    final answered = effect.view.answers.length != current.answers.length;
    view = effect.view;
    notifyListeners();
    if (identical(effect.view, current) && effect.attempt == null) return;
    cueAnswer(app, effect.view.mark);
    try {
      if (effect.attempt != null) {
        await app.recordAttempt(effect.attempt!);
      }
      await _persist();
      if (answered) await _rememberProgress(view!);
    } catch (_) {
      view = current;
      app.banner = app.copy.couldNotSave;
      app.notifyListeners();
      notifyListeners();
      return;
    }
    if (!effect.wait) {
      await _openedNext(current, effect.view);
      return;
    }
    _timer?.cancel();
    _timer = Timer(correctAdvance, () async {
      final latest = view;
      if (latest == null) return;
      view = practiceAdvance(latest).view;
      if (view!.phase == 'done') {
        _captureElapsed();
        view = view!.copy(elapsedMs: _bankedMs);
        reportDue = true;
        await _recordFinished(view!);
      } else {
        await _persist();
        if (app.settings.readAloudEnabled) {
          final prompt = view!.current?.prompt;
          if (prompt != null) unawaited(app.voice.speak(prompt));
        }
      }
      notifyListeners();
    });
  }

  /// A correct step moves on immediately, so the round may already be done.
  Future<void> _openedNext(PracticeView before, PracticeView next) async {
    if (next.phase == 'done') {
      _captureElapsed();
      view = next.copy(elapsedMs: _bankedMs);
      reportDue = true;
      await _recordFinished(view!);
      notifyListeners();
      return;
    }
    if (next.index == before.index || !app.settings.readAloudEnabled) return;
    final prompt = next.current?.prompt;
    if (prompt != null) unawaited(app.voice.speak(prompt));
  }

  Future<void> _recordFinished(PracticeView done) async {
    if (_logged) return;
    try {
      await app.finishRound(done.learnerId);
    } catch (_) {}
    if (await _rememberProgress(done)) _logged = true;
  }

  String _practiceType(PracticeView done) {
    if (done.recordType.isNotEmpty) return done.recordType;
    if (done.repairWrongId != null) return 'repair';
    if (done.trickId.startsWith('scan:')) return 'scan';
    return 'trick:${done.trickId}';
  }

  int _liveElapsed() {
    final extra = _clockAt == null
        ? 0
        : DateTime.now().difference(_clockAt!).inMilliseconds;
    return _bankedMs + extra;
  }

  /// Saves answered questions from a round that is still open.
  Future<bool> _rememberProgress(PracticeView done) async {
    if (_logged || done.answers.isEmpty) return true;
    try {
      await app.keepTraining(
        learnerId: done.learnerId,
        type: _practiceType(done),
        durationMs: max(done.elapsedMs, _liveElapsed()),
        questions: done.answers,
        id: done.logId,
      );
      return true;
    } catch (_) {
      app.banner = app.copy.couldNotSave;
      app.notifyListeners();
      return false;
    }
  }

  Future<void> _persist() async {
    final current = view;
    if (current == null || current.phase == 'done') return;
    await app.rememberSnapshot(
      SessionSnapshot(
        learnerId: current.learnerId,
        module: 'learn',
        trickId: current.trickId,
        localDate: app.clock.today,
        payload: jsonEncode(current.toJson()),
        updatedAt: app.clock.now().toUtc(),
      ),
    );
  }

  Future<void> leave() async {
    _timer?.cancel();
    _captureElapsed();
    if (view != null) view = view!.copy(elapsedMs: _bankedMs);
    if (view != null) await _rememberProgress(view!);
    await _persist();
  }

  /// Drops the open round without writing it back.
  void discard() {
    _timer?.cancel();
    view = null;
    reportDue = false;
    _logged = true;
    _clockAt = null;
    notifyListeners();
  }

  void _beginClock() {
    _bankedMs = 0;
    _clockAt = DateTime.now();
    reportDue = false;
  }

  void _resumeClock() {
    _bankedMs = view?.elapsedMs ?? 0;
    _clockAt = DateTime.now();
  }

  void _captureElapsed() {
    if (_clockAt == null) return;
    _bankedMs += DateTime.now().difference(_clockAt!).inMilliseconds;
    _clockAt = null;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

class SpeedController extends ChangeNotifier {
  SpeedController(this.app);

  final AppController app;
  SpeedView? view;
  Timer? _flash;
  Timer? _ticker;
  DateTime? _clockAt;
  int _bankedMs = 0;
  bool reportDue = false;
  bool _logged = false;
  bool _leveled = false;
  final Random _rng = Random();

  Future<void> start(SpeedConfig config, {String recordType = 'speed'}) async {
    final learner = app.active;
    if (learner == null) return;
    final counted = config.limitMode == 'time'
        ? config.copyWith(limitMode: 'count', limitValue: 20)
        : config;
    final track = practiceLevelTrack(recordType);
    final practice = track == null
        ? const PracticeLevel()
        : app.practiceLevelFor(learner.id, track);
    var items = switch ((recordType, canonicalGrade(learner.grade))) {
      ('daily', 'K') => buildKindergartenDaily(_rng),
      ('daily', '1') => buildGradeOneDaily(_rng),
      ('daily', '2') => buildGradeTwoDaily(_rng),
      ('daily', '3') => buildGradeThreeDaily(_rng),
      ('daily', '4') => buildGradeFourDaily(_rng),
      ('daily', '5') => buildGradeFiveDaily(_rng),
      _ => buildSpeedQueue(counted, learner.grade, _rng, level: practice.level),
    };
    if (recordType == 'daily' &&
        practice.level > 0 &&
        digitDrillApplies(counted, learner.grade)) {
      items = retargetDigitTail(
        SpeedView.start(
          learnerId: learner.id,
          grade: learner.grade,
          config: counted,
          items: items,
          previousBest: 0,
          recordType: 'daily',
          level: practice.level,
        ),
        0,
        practice.level,
        _rng,
      );
    }
    if (digitDrillApplies(counted, learner.grade) &&
        counted.limitMode == 'count' &&
        items.length * 10 < counted.limitValue * 8) {
      app.banner = app.copy.pick(
        '可提高题量或调大位数模式',
        'Try a larger count, or a bigger digit mode.',
      );
    }
    final best = await app.bestFor(learner.id, counted);
    view = SpeedView.start(
      learnerId: learner.id,
      grade: learner.grade,
      config: counted,
      items: items,
      previousBest: best,
      recordType: recordType,
      level: practice.level,
    );
    _logged = false;
    _leveled = false;
    _bankedMs = 0;
    _clockAt = DateTime.now();
    reportDue = false;
    await _persist();
    _ensureTicker();
    notifyListeners();
    if (app.settings.readAloudEnabled) {
      final prompt = view?.current?.prompt;
      if (prompt != null) unawaited(app.voice.speak(prompt));
    }
  }

  /// Starts the same round again and keeps its practice-log name.
  Future<void> repeat() async {
    final current = view;
    if (current == null) return;
    final type = current.recordType.isNotEmpty
        ? current.recordType
        : speedTrainingType(current.config, current.grade);
    await start(current.config, recordType: type);
  }

  Future<void> resume(SessionSnapshot snapshot) async {
    view = SpeedView.fromJson(
      jsonDecode(snapshot.payload) as Map<String, dynamic>,
    );
    _logged = false;
    _leveled = false;
    _bankedMs = view?.elapsedMs ?? 0;
    _clockAt = view != null && !view!.paused && !view!.done
        ? DateTime.now()
        : null;
    if (view != null && !view!.paused && !view!.done) _ensureTicker();
    notifyListeners();
  }

  void key(String value) {
    final current = view;
    if (current == null) return;
    final effect = speedKey(current, value);
    if (identical(effect.view, current)) return;
    view = effect.view;
    notifyListeners();
  }

  void replaceDraft(String draft) {
    final current = view;
    if (current == null) return;
    final effect = speedReplace(current, draft);
    if (identical(effect.view, current)) return;
    view = effect.view;
    notifyListeners();
  }

  Future<void> submit() async {
    final current = view;
    if (current == null) return;
    final effect = speedSubmit(current);
    view = effect.view;
    notifyListeners();
    if (effect.attempt == null) return;
    cueAnswer(app, effect.attempt!.correct ? 'correct' : 'wrong');
    try {
      await app.recordAttempt(effect.attempt!);
      await _persist();
    } catch (_) {
      view = current;
      app.banner = app.copy.couldNotSave;
      app.notifyListeners();
      notifyListeners();
      return;
    }
    if (effect.finished) {
      await _finish();
      return;
    }
    await _rememberSpeed();
    _flash?.cancel();
    _flash = Timer(correctAdvance, () async {
      final latest = view;
      if (latest == null) return;
      view = speedReveal(latest, _rng).view;
      await _persist();
      notifyListeners();
      if (app.settings.readAloudEnabled) {
        final prompt = view?.current?.prompt;
        if (prompt != null) unawaited(app.voice.speak(prompt));
      }
    });
  }

  void pause() {
    final current = view;
    if (current == null || current.done) return;
    _captureElapsed();
    view = speedPause(current, paused: true).view.copy(elapsedMs: _bankedMs);
    _ticker?.cancel();
    _ticker = null;
    _clockAt = null;
    notifyListeners();
    _persist();
    unawaited(app.voice.stop());
  }

  void resumeRunning() {
    final current = view;
    if (current == null || current.done) return;
    view = speedPause(current, paused: false).view;
    _clockAt = DateTime.now();
    _ensureTicker();
    notifyListeners();
    _persist();
  }

  void onBackground(Duration away) {
    if (away > const Duration(seconds: 3)) pause();
  }

  void _ensureTicker() {
    if (_ticker != null && _ticker!.isActive) return;
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(milliseconds: 200), (_) => _tick());
  }

  void _tick() {
    final current = view;
    if (current == null || current.paused || current.done) return;
    final elapsed = _elapsedNow();
    if (elapsed == current.elapsedMs) return;
    view = current.copy(elapsedMs: elapsed);
    notifyListeners();
  }

  void _captureElapsed() {
    if (_clockAt != null) {
      _bankedMs += DateTime.now().difference(_clockAt!).inMilliseconds;
      _clockAt = null;
    }
  }

  int _elapsedNow() {
    final extra = _clockAt == null
        ? 0
        : DateTime.now().difference(_clockAt!).inMilliseconds;
    return _bankedMs + extra;
  }

  Future<void> _finish() async {
    final current = view;
    if (current == null) return;
    _ticker?.cancel();
    _ticker = null;
    _flash?.cancel();
    _captureElapsed();
    view = current.copy(done: true, elapsedMs: _bankedMs);
    reportDue = true;
    notifyListeners();
    try {
      await app.finishSpeed(view!, durationMs: _bankedMs);
      if (!_leveled) {
        await app.advancePracticeLevel(view!);
        _leveled = true;
      }
    } catch (_) {
      app.banner = app.copy.couldNotSave;
      app.notifyListeners();
    }
    if (_logged) {
      notifyListeners();
      return;
    }
    if (await _rememberSpeed()) _logged = true;
    notifyListeners();
  }

  Future<void> leave() async {
    _captureElapsed();
    if (view != null) view = view!.copy(elapsedMs: _bankedMs);
    await _rememberSpeed();
    await _persist();
  }

  /// Drops the open round without writing it back.
  void discard() {
    _flash?.cancel();
    _ticker?.cancel();
    _ticker = null;
    view = null;
    reportDue = false;
    _logged = true;
    _clockAt = null;
    notifyListeners();
  }

  String _speedType(SpeedView done) {
    if (done.recordType.isNotEmpty) return done.recordType;
    return speedTrainingType(done.config, done.grade);
  }

  /// Saves answered questions from a speed round that is still open.
  Future<bool> _rememberSpeed() async {
    final done = view;
    if (_logged || done == null || done.answers.isEmpty) return true;
    try {
      await app.keepTraining(
        learnerId: done.learnerId,
        type: _speedType(done),
        durationMs: max(done.elapsedMs, _elapsedNow()),
        questions: done.answers,
        id: done.logId,
      );
      return true;
    } catch (_) {
      app.banner = app.copy.couldNotSave;
      app.notifyListeners();
      return false;
    }
  }

  Future<void> _persist() async {
    final current = view;
    if (current == null || current.done) return;
    await app.rememberSnapshot(
      SessionSnapshot(
        learnerId: current.learnerId,
        module: 'speed',
        trickId: null,
        localDate: app.clock.today,
        payload: jsonEncode(current.toJson()),
        updatedAt: app.clock.now().toUtc(),
      ),
    );
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _flash?.cancel();
    super.dispose();
  }
}

int _gradeRank(String grade) {
  final index = grades.indexOf(canonicalGrade(grade));
  return index < 0 ? 0 : index;
}
