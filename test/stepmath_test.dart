import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:stepmath/app/providers.dart';
import 'package:stepmath/app/session.dart';
import 'package:stepmath/app/sign_in_failure.dart';
import 'package:stepmath/pages/error_collection_page.dart';
import 'package:stepmath/pages/extra_pages.dart';
import 'package:stepmath/l10n/copy.dart';
import 'package:stepmath/pages/training_record_page.dart';
import 'package:stepmath/pages/home_pages.dart';
import 'package:stepmath/pages/learn_pages.dart';
import 'package:stepmath/pages/sign_in_page.dart';
import 'package:stepmath/pages/speed_form.dart';
import 'package:stepmath/app/theme.dart';
import 'package:stepmath/ui/add_child_guide.dart';
import 'package:stepmath/ui/avatars.dart';
import 'package:stepmath/ui/pinned_child_header.dart';
import 'package:stepmath/ui/handwriting.dart';
import 'package:stepmath/ui/kit.dart';
import 'package:stepmath/ui/platform_prompt.dart';
import 'package:stepmath/data/hive_store.dart';
import 'package:stepmath/domain/catalog.dart';
import 'package:stepmath/domain/core.dart';
import 'package:stepmath/domain/engine.dart';
import 'package:stepmath/domain/learning_report.dart';
import 'package:stepmath/domain/machines.dart';
import 'package:stepmath/app/gemini_grading_service.dart';
import 'package:stepmath/domain/error_question.dart';
import 'package:stepmath/export/pdfs.dart';
import 'package:stepmath/domain/grade_marks.dart';
import 'package:stepmath/domain/mistake_review.dart';
import 'package:image/image.dart' as img;
import 'package:stepmath/app/play_plans.dart';
import 'package:stepmath/domain/training_record.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('wrong-problem practice needs a signed-in parent', () {
    expect(accountEmailError('parent@example.com'), isNull);
    expect(accountEmailError('parent'), 'Enter an email address.');
    expect(newPasswordError('short', 'short'), 'Use at least 8 characters.');
    expect(
      newPasswordError('password1', 'password2'),
      'Those passwords do not match.',
    );
    expect(newPasswordError('password1', 'password1'), isNull);
    expect(
      errorTrainingAllowed(
        signedIn: true,
        subscribed: false,
        playBilling: false,
      ),
      isTrue,
    );
    expect(
      errorTrainingAllowed(
        signedIn: false,
        subscribed: true,
        playBilling: true,
      ),
      isFalse,
    );
    expect(
      errorTrainingAllowed(
        signedIn: true,
        subscribed: false,
        playBilling: true,
      ),
      isFalse,
    );
    expect(
      errorTrainingAllowed(signedIn: true, subscribed: true, playBilling: true),
      isTrue,
    );
  });

  test('a free Play offer is chosen ahead of the base plan', () {
    final chosen = choosePlayOffer(const [
      PlayOfferSlice(
        token: 'base',
        offerId: null,
        firstMicros: 59990000,
        recurringPrice: r'$59.99',
        recurringPeriod: 'P1Y',
        firstPeriod: 'P1Y',
        phaseCount: 1,
      ),
      PlayOfferSlice(
        token: 'trial',
        offerId: 'trial',
        firstMicros: 0,
        recurringPrice: r'$59.99',
        recurringPeriod: 'P1Y',
        firstPeriod: 'P7D',
        phaseCount: 2,
      ),
    ]);
    expect(chosen?.token, 'trial');
    expect(chosen?.price, r'$59.99');
    expect(chosen?.trialPeriod, 'P7D');
    expect(
      choosePlayOffer(const [
        PlayOfferSlice(
          token: 'month',
          offerId: null,
          firstMicros: 7990000,
          recurringPrice: r'$7.99',
          recurringPeriod: 'P1M',
          firstPeriod: 'P1M',
          phaseCount: 1,
        ),
      ])?.trialPeriod,
      isNull,
    );
  });

  test('fixed tricks match the worked examples', () {
    expect(makeTen(8, 7).steps.map((step) => step.answer), ['2', '5', '15']);
    expect(makeTen(8, 7).finalAnswer, '15');
    expect(nearHundredAdd(97, 96).finalAnswer, '193');
    expect(nearHundredSub(150, 97).finalAnswer, '53');
    expect(timesFive(48).finalAnswer, '240');
    expect(timesEleven(35).finalAnswer, '385');
    expect(timesElevenCarry(48).finalAnswer, '528');
    expect(complements(2, 6, 4).finalAnswer, '624');
    expect(squareEndsFive(4).finalAnswer, '2025');
    expect(divideByFive(48).finalAnswer, '9.6');
    expect(percentOf(10, 80).finalAnswer, '8');
    expect(percentOf(1, 80).finalAnswer, '0.8');
  });

  test('6.3 and 6.30 are the same answer', () {
    expect(sameNumber('6.3', '6.30'), isTrue);
    expect(sameNumber('8', '8.00'), isTrue);
    expect(sameNumber('', '8'), isFalse);
    expect(sameNumber('6.33', '6.3'), isFalse);
    expect(sameNumber('1/2', '0.5'), isTrue);
    expect(sameNumber('-1/2', '-0.5'), isTrue);
    expect(sameNumber('-3', '-3.0'), isTrue);
    expect(sameNumber('3,5', '3,5'), isTrue);
    expect(sameNumber('3/5', '3,5'), isTrue);
    expect(sameNumber('0.6', '3,5'), isFalse);
    expect(sameNumber('6,10', '3,5'), isTrue);
    expect(sameNumber('8/5', '16,10'), isTrue);
    expect(sameNumber('8/5', '16/10'), isTrue);
    expect(sameNumber('7/5', '16,10'), isFalse);
    expect(sameNumber('1', '10,10'), isTrue);
    expect(sameNumber('1', '2/2'), isTrue);
    expect(sameNumber('10/10', '10,10'), isTrue);
    expect(legalDraft('1/2'), isTrue);
    expect(legalDraft('3,5'), isTrue);
    expect(legalDraft('3,'), isTrue);
    expect(legalDraft('3,5,1'), isFalse);
    expect(legalDraft('-12.5'), isTrue);
    expect(legalDraft('1/2/3'), isFalse);
    expect(applyKey('3', '/'), '3/');
    expect(applyKey('3/', '5'), '3/5');
    expect(applyKey('3/5', '/'), isNull);
    expect(legalDraft('3/'), isTrue);
  });

  test('keypad rejects a second dot, a sign, and a ninth character', () {
    expect(applyKey('1', '.'), '1.');
    expect(applyKey('1.2', '.'), isNull);
    expect(applyKey('1', '-'), isNull);
    expect(applyKey('1', 'a'), isNull);
    expect(applyKey('12345678', '9'), isNull);
    expect(applyKey('12345678', 'delete'), '1234567');
    expect(applyKey('', '.'), '0.');
  });

  test('handwriting reads a number and replaces the draft', () {
    expect(readHandAnswer('36'), '36');
    expect(readHandAnswer('8'), '8');
    expect(readHandAnswer('1O'), '10');
    expect(readHandAnswer('S'), '5');
    expect(readHandAnswer('6.5'), '6.5');
    expect(readHandAnswer('hello'), '');
    expect(readHandAnswer('-12'), '-12');
    expect(readHandAnswer('−3.5'), '-3.5');
    expect(readHandAnswer('3/10'), '3/10');
    expect(readHandAnswer('-1/2'), '-1/2');
    expect(pickInkAnswer(['-1/2']), '-1/2');
    expect(pickInkAnswer(['hello', '12']), '12');
    expect(pickInkAnswer(['.']), isNull);
    final view = PracticeView.start(
      learnerId: 'a',
      trickId: 't',
      items: const [
        Problem(
          trickId: 't',
          prompt: '8 + 7',
          finalAnswer: '15',
          steps: [StepAsk(1, '8 + 7', '15')],
        ),
      ],
    );
    expect(practiceReplace(view, '15').view.draft, '15');
    expect(identical(practiceReplace(view, 'no').view, view), isTrue);
  });

  test('mastery needs 20 finals at 90 percent', () {
    final almost = scoreFinals(
      List.filled(18, true),
      latestCorrect: true,
      previousConsecutive: 18,
    );
    expect(almost.window, 19);
    expect(almost.mastered, isFalse);
    final low = scoreFinals(
      [...List.filled(16, true), false, false, false],
      latestCorrect: false,
      previousConsecutive: 0,
    );
    expect(low.window, 20);
    expect(low.correctInWindow, 16);
    expect(low.mastered, isFalse);
    final ready = scoreFinals(
      [...List.filled(17, true), false, true],
      latestCorrect: true,
      previousConsecutive: 1,
    );
    expect(ready.correctInWindow, 19);
    expect(ready.mastered, isTrue);
    final reset = scoreFinals(
      List.filled(19, true),
      latestCorrect: false,
      previousConsecutive: 19,
    );
    expect(reset.consecutive, 0);
  });

  test('a calendar gap stays on dates when the clock springs or falls', () {
    expect(dayGap('2026-03-07', '2026-03-09'), 2);
    expect(addDays('2026-03-08', 1), '2026-03-09');
    expect(addDays('2026-03-07', 2), '2026-03-09');
    expect(addDays('2026-11-01', 1), '2026-11-02');
  });

  test('a local day counts once and one skip covers a single miss', () {
    final first = completeStreak(
      count: 0,
      lastDate: null,
      skipWeek: null,
      skipUsed: false,
      today: '2026-11-19',
      thisWeek: '2026-11-16',
    );
    expect(first.count, 1);
    final again = completeStreak(
      count: first.count,
      lastDate: first.lastDate,
      skipWeek: first.skipWeek,
      skipUsed: first.skipUsed,
      today: '2026-11-19',
      thisWeek: '2026-11-16',
    );
    expect(again.changed, isFalse);
    final held = rollStreak(
      count: 4,
      lastDate: '2026-11-17',
      skipWeek: '2026-11-16',
      skipUsed: false,
      notice: null,
      today: '2026-11-19',
      thisWeek: '2026-11-16',
    );
    expect(held.count, 4);
    expect(held.skipUsed, isTrue);
    expect(held.lastDate, '2026-11-18');
    final reset = rollStreak(
      count: 4,
      lastDate: '2026-11-16',
      skipWeek: '2026-11-16',
      skipUsed: true,
      notice: null,
      today: '2026-11-19',
      thisWeek: '2026-11-16',
    );
    expect(reset.count, 0);
  });

  test('grade speed defaults', () {
    expect(canonicalGrade('basic'), '1');
    expect(canonicalGrade('middle'), '3');
    expect(canonicalGrade('advanced'), '5');
    expect(speedDefault('K').limitMode, 'count');
    expect(speedDefault('K').limitValue, 20);
    expect(speedDefault('1').digitMax, 2);
    expect(speedDefault('2').digitMin, 2);
    expect(speedDefault('3').digitMax, 1);
    expect(speedDefault('4').digitMax, 2);
    expect(speedDefault('5').operation, 'mixed');
    for (final grade in grades) {
      expect(speedDefault(grade).operation, 'mixed');
      final config = dailyPractice(grade);
      final items = buildSpeedQueue(config, grade, Random(1));
      expect(items, hasLength(20));
      expect(items.map((item) => item.prompt).toSet().length, greaterThan(1));
      expect(isDailyPractice(config, grade), isTrue);
    }
  });

  test('speed practice counts step from 10 to 60', () {
    expect(SpeedForm.counts, [10, 20, 30, 40, 60]);
    expect(speedDefault('1').limitValue, 20);
    expect(
      speedSetupFor(
        speedDefault('1').copyWith(limitValue: 100),
        '1',
      ).limitValue,
      20,
    );
    final items = buildSpeedQueue(
      speedDefault('1').copyWith(limitValue: 60),
      '1',
      Random(1),
    );
    expect(items, hasLength(60));
  });

  test('speed settings stay after the app is opened again', () async {
    final directory = await Directory.systemTemp.createTemp('stepmath-speed');
    final catalog = Catalog.parse(
      await File('assets/tricks/catalog.json').readAsString(),
    );
    final store = HiveAppStore();
    await store.init(path: directory.path);
    final app = AppController(store: store, catalog: catalog);
    await app.boot();
    expect(await app.signInAsGuest(), isNull);
    expect(await app.createLearner(name: 'Ava', grade: '2'), isNull);
    final learner = app.active!;
    await app.rememberSpeedConfig(
      learner.id,
      speedDefault('2').copyWith(
        operation: 'subtraction',
        digitMin: 1,
        digitMax: 3,
        limitValue: 40,
      ),
    );
    expect(app.speedConfigFor(app.active!).limitValue, 40);
    expect(app.speedConfigFor(app.active!).operation, 'subtraction');
    await store.close();

    final again = HiveAppStore();
    await again.init(path: directory.path);
    final reopened = AppController(store: again, catalog: catalog);
    await reopened.boot();
    final restored = reopened.speedConfigFor(reopened.active!);
    expect(restored.limitValue, 40);
    expect(restored.operation, 'subtraction');
    expect(restored.digitMin, 1);
    expect(restored.digitMax, 3);
    expect(restored.limitMode, 'count');
    await again.close();
    await directory.delete(recursive: true);
  });

  test('kindergarten daily practice covers the early number skills', () {
    final items = buildKindergartenDaily(Random(4));
    expect(items, hasLength(20));
    expect(items.where((item) => item.trickId == 'k-one-more'), hasLength(2));
    expect(items.where((item) => item.trickId == 'k-one-less'), hasLength(1));
    expect(items.where((item) => item.trickId == 'k-pairs-5'), hasLength(2));
    expect(items.where((item) => item.trickId == 'k-pairs-10'), hasLength(1));
    expect(
      items.where((item) => item.trickId == 'speed:addition'),
      hasLength(7),
    );
    expect(
      items.where((item) => item.trickId == 'speed:subtraction'),
      hasLength(7),
    );
    for (final item in items) {
      expect(item.prompt.contains('×') || item.prompt.contains('÷'), isFalse);
      expect(int.parse(item.finalAnswer), inInclusiveRange(0, 10));
    }
    final plain = RegExp(r'^(\d+) ([+−]) (\d+)$');
    for (final item in items) {
      final match = plain.firstMatch(item.prompt);
      if (match == null) continue;
      final a = int.parse(match.group(1)!);
      final b = int.parse(match.group(3)!);
      if (match.group(2) == '+') {
        expect(a + b, lessThanOrEqualTo(10));
      } else {
        expect(b, lessThanOrEqualTo(a));
      }
    }
  });

  test('one training round does not repeat a question', () {
    void unique(List<Problem> items) {
      final prompts = items.map(shownQuestion).toList();
      expect(prompts.toSet(), hasLength(prompts.length));
    }

    for (final seed in [1, 4, 9, 21]) {
      unique(buildKindergartenDaily(Random(seed)));
      unique(buildGradeOneDaily(Random(seed)));
      unique(buildGradeTwoDaily(Random(seed)));
      unique(buildGradeThreeDaily(Random(seed)));
      unique(buildGradeFourDaily(Random(seed)));
      unique(buildGradeFiveDaily(Random(seed)));
      expect(buildKindergartenDaily(Random(seed)), hasLength(20));
      expect(buildGradeOneDaily(Random(seed)), hasLength(20));
      expect(buildGradeTwoDaily(Random(seed)), hasLength(20));
      expect(buildGradeThreeDaily(Random(seed)), hasLength(20));
      expect(buildGradeFourDaily(Random(seed)), hasLength(20));
      expect(buildGradeFiveDaily(Random(seed)), hasLength(20));
    }
    final doubles = buildLearnRound(
      trickId: 'k-doubles',
      standard: true,
      reviews: [doublesTo(2), doublesTo(2)],
      rng: Random(2),
    );
    unique(doubles);
    expect(doubles, hasLength(5));
    expect(doubles.where((item) => item.prompt == '2 + 2'), hasLength(1));
    final speed = buildSpeedQueue(speedDefault('3'), '3', Random(1));
    unique(speed);
    expect(speed, hasLength(20));
    final counted = buildSpeedQueue(
      speedDefault('1').copyWith(limitValue: 60),
      '1',
      Random(1),
    );
    unique(counted);
    expect(counted, hasLength(60));
  });

  test('one practice round has at most one division by the same number', () {
    int equalDivisions(List<Problem> items) => items
        .where((item) => dividendMatchesDivisor(shownQuestion(item)))
        .length;

    for (final seed in [1, 3, 7, 11]) {
      expect(
        equalDivisions(buildGradeThreeDaily(Random(seed))),
        lessThanOrEqualTo(1),
      );
      expect(
        equalDivisions(buildGradeFourDaily(Random(seed))),
        lessThanOrEqualTo(1),
      );
      final facts = buildSpeedQueue(
        speedDefault('3').copyWith(operation: 'division', limitValue: 20),
        '3',
        Random(seed),
      );
      expect(
        equalDivisions(facts),
        0,
        reason: facts.map((e) => e.prompt).join(', '),
      );
      final wide = buildSpeedQueue(
        speedDefault('4').copyWith(operation: 'division', limitValue: 20),
        '4',
        Random(seed),
      );
      expect(equalDivisions(wide), lessThanOrEqualTo(1));
      final halves = buildLearnRound(
        trickId: 'g2-div-2',
        standard: true,
        reviews: const [],
        rng: Random(seed),
      );
      expect(equalDivisions(halves), lessThanOrEqualTo(1));
    }
  });

  test('first grade daily practice stays inside the grade 1 facts', () {
    final items = buildGradeOneDaily(Random(4));
    expect(items, hasLength(20));
    expect(
      items.where((item) => item.trickId == 'speed:addition'),
      hasLength(6),
    );
    expect(
      items.where((item) => item.trickId == 'speed:subtraction'),
      hasLength(5),
    );
    expect(items.where((item) => item.trickId == 'g1-doubles'), hasLength(2));
    expect(
      items.where((item) => item.trickId == 'g1-near-doubles'),
      hasLength(2),
    );
    expect(items.where((item) => item.trickId == 'g1-pairs-20'), hasLength(2));
    expect(items.where((item) => item.trickId == 'g1-ten-more'), hasLength(1));
    expect(items.where((item) => item.trickId == 'g1-ten-less'), hasLength(1));
    expect(items.where((item) => item.trickId == 'g1-add-tens'), hasLength(1));
    for (final item in items) {
      expect(item.prompt.contains('×') || item.prompt.contains('÷'), isFalse);
      expect(int.parse(item.finalAnswer), inInclusiveRange(0, 100));
    }
  });

  test('second grade daily practice stays inside the grade 2 facts', () {
    final items = buildGradeTwoDaily(Random(4));
    expect(items, hasLength(20));
    expect(
      items.where((item) => item.trickId == 'speed:addition'),
      hasLength(8),
    );
    expect(
      items.where((item) => item.trickId == 'speed:subtraction'),
      hasLength(6),
    );
    expect(items.where((item) => item.trickId == 'g2-pairs-100'), hasLength(1));
    expect(
      items.where((item) => item.trickId == 'g2-hundred-more'),
      hasLength(1),
    );
    expect(
      items.where((item) => item.trickId == 'g2-hundred-less'),
      hasLength(1),
    );
    expect(items.where((item) => item.trickId == 'g2-times-2'), hasLength(1));
    expect(items.where((item) => item.trickId == 'g2-times-5'), hasLength(1));
    expect(items.where((item) => item.trickId == 'g2-times-10'), hasLength(1));
    for (final item in items) {
      final answer = int.parse(item.finalAnswer);
      expect(answer, inInclusiveRange(0, 1000));
    }
  });

  test('third grade daily practice stays inside the grade 3 facts', () {
    final items = buildGradeThreeDaily(Random(3));
    expect(items, hasLength(20));
    expect(
      items.where((item) => item.trickId == 'speed:multiplication'),
      hasLength(4),
    );
    expect(
      items.where((item) => item.trickId == 'speed:division'),
      hasLength(4),
    );
    expect(
      items.where((item) => item.trickId == 'speed:addition'),
      hasLength(2),
    );
    expect(
      items.where((item) => item.trickId == 'speed:subtraction'),
      hasLength(1),
    );
    expect(
      items.where((item) => item.trickId == 'g3-times-tens'),
      hasLength(2),
    );
    expect(
      items.where((item) => item.trickId == 'g3-plus-hundreds'),
      hasLength(2),
    );
    expect(
      items.where((item) => item.trickId == 'g3-minus-hundreds'),
      hasLength(2),
    );
    expect(items.where((item) => item.trickId == 'g3-round-10'), hasLength(2));
    expect(items.where((item) => item.trickId == 'g3-round-100'), hasLength(1));
    for (final item in items) {
      final answer = int.parse(item.finalAnswer);
      expect(answer, inInclusiveRange(0, 1000));
      if (item.trickId == 'speed:multiplication') {
        final match = RegExp(r'^([346789]) × ([2-9])$').firstMatch(item.prompt);
        expect(match, isNotNull, reason: item.prompt);
      }
      if (item.trickId == 'speed:division') {
        final match = RegExp(r'^(\d+) ÷ ([34678])$').firstMatch(item.prompt);
        expect(match, isNotNull, reason: item.prompt);
        final dividend = int.parse(match!.group(1)!);
        final divisor = int.parse(match.group(2)!);
        expect(dividend % divisor, 0);
      }
      if (item.trickId == 'g3-times-tens') {
        expect(RegExp(r'^[2-9] × [2-9]0$').hasMatch(item.prompt), isTrue);
      }
    }
    expect(spokenPrompt('round 47 to 10'), '把四十七四舍五入到整十');
    expect(
      spokenPrompt('round 260 to 100', language: 'en'),
      'round two hundred sixty to the nearest hundred',
    );
  });

  test('fourth grade daily practice stays inside the grade 4 facts', () {
    final items = buildGradeFourDaily(Random(4));
    expect(items, hasLength(20));
    expect(
      items.where((item) => item.trickId == 'speed:multiplication'),
      hasLength(2),
    );
    expect(
      items.where((item) => item.trickId == 'speed:division'),
      hasLength(3),
    );
    expect(items.where((item) => item.trickId == 'g4-by-digit'), hasLength(2));
    expect(
      items.where((item) => item.trickId == 'g4-three-by-digit'),
      hasLength(2),
    );
    expect(
      items.where((item) => item.trickId == 'g4-two-by-two'),
      hasLength(2),
    );
    expect(items.where((item) => item.trickId == 'g4-times-9'), hasLength(1));
    expect(items.where((item) => item.trickId == 'g4-times-12'), hasLength(1));
    expect(items.where((item) => item.trickId == 'g4-times-100'), hasLength(1));
    expect(items.where((item) => item.trickId == 'g4-div-10'), hasLength(1));
    expect(items.where((item) => item.trickId == 'g4-div-100'), hasLength(1));
    expect(items.where((item) => item.trickId == 'g4-plus-1000'), hasLength(1));
    expect(
      items.where((item) => item.trickId == 'g4-minus-1000'),
      hasLength(1),
    );
    expect(
      items.where((item) => item.trickId == 'g4-round-1000'),
      hasLength(1),
    );
    expect(
      items.where((item) => item.trickId == 'g4-three-factors'),
      hasLength(1),
    );
    for (final item in items) {
      final answer = double.parse(item.finalAnswer);
      expect(answer, inInclusiveRange(0, 10000));
      if (item.trickId == 'speed:multiplication') {
        expect(RegExp(r'^\d{2} × [2-9]$').hasMatch(item.prompt), isTrue);
      }
      if (item.trickId == 'speed:division') {
        final match = RegExp(r'^(\d+) ÷ (\d+)$').firstMatch(item.prompt);
        expect(match, isNotNull, reason: item.prompt);
        final dividend = int.parse(match!.group(1)!);
        final divisor = int.parse(match.group(2)!);
        expect(divisor, inInclusiveRange(2, 12));
        expect(dividend % divisor, 0);
        expect(dividend ~/ divisor, inInclusiveRange(2, 12));
      }
      if (item.trickId == 'g4-div-10') {
        expect(item.finalAnswer.contains('.'), isTrue);
      }
    }
    expect(spokenPrompt('round 2460 to 1000'), '把二千四百六十四舍五入到整千');
    expect(
      spokenPrompt('round 3500 to 1000', language: 'en'),
      'round three thousand five hundred to the nearest thousand',
    );
  });

  test('fifth grade daily practice stays inside the grade 5 facts', () {
    final items = buildGradeFiveDaily(Random(5));
    expect(items, hasLength(20));
    expect(
      items.where((item) => item.trickId == 'g5-add-tenths'),
      hasLength(2),
    );
    expect(
      items.where((item) => item.trickId == 'g5-sub-tenths'),
      hasLength(2),
    );
    expect(
      items.where((item) => item.trickId == 'g5-tenths-times'),
      hasLength(2),
    );
    expect(
      items.where((item) => item.trickId == 'g5-decimal-times-10'),
      hasLength(1),
    );
    expect(
      items.where((item) => item.trickId == 'g5-decimal-times-100'),
      hasLength(1),
    );
    expect(
      items.where((item) => item.trickId == 'g5-decimal-div-10'),
      hasLength(1),
    );
    expect(items.where((item) => item.trickId == 'g5-div-1000'), hasLength(1));
    expect(items.where((item) => item.trickId == 'g5-half'), hasLength(1));
    expect(
      items.where((item) => item.trickId == 'g5-fraction-of'),
      hasLength(1),
    );
    expect(
      items.where((item) => item.trickId == 'g5-percent-50'),
      hasLength(1),
    );
    expect(
      items.where((item) => item.trickId == 'g5-percent-25'),
      hasLength(1),
    );
    expect(
      items.where((item) => item.trickId == 'g5-percent-10'),
      hasLength(1),
    );
    expect(
      items.where((item) => item.trickId == 'g5-percent-20'),
      hasLength(1),
    );
    expect(
      items.where((item) => item.trickId == 'g5-round-whole'),
      hasLength(1),
    );
    expect(
      items.where((item) => item.trickId == 'g5-round-tenth'),
      hasLength(1),
    );
    expect(items.where((item) => item.trickId == 'g5-cube'), hasLength(1));
    expect(items.where((item) => item.trickId == 'g5-times-50'), hasLength(1));
    for (final item in items) {
      final answer = double.parse(item.finalAnswer);
      expect(answer, inInclusiveRange(0, 1000));
      if (item.trickId == 'g5-div-1000') {
        expect(item.prompt.endsWith('÷ 1000'), isTrue);
      }
      if (item.trickId == 'g5-fraction-of') {
        expect(RegExp(r'^[234]/[45] × \d+$').hasMatch(item.prompt), isTrue);
      }
    }
    expect(spokenPrompt('round 3.6 to 1'), '把三点六四舍五入到整数');
    expect(
      spokenPrompt('round 3.64 to 0.1', language: 'en'),
      'round three point six four to the nearest tenth',
    );
  });

  test('today\'s daily practice tally', () {
    const grade = '1';
    final daily = dailyPractice(grade);
    final today = DateTime(2026, 11, 26, 9, 30);
    final todayKey = formatYmd(today);
    final rounds = [
      SpeedRound(
        id: 'daily',
        learnerId: 'learner',
        operation: daily.operation,
        digitMin: daily.digitMin,
        digitMax: daily.digitMax,
        limitMode: 'count',
        limitValue: daily.limitValue,
        correctCount: 16,
        durationMs: 40000,
        createdAt: today.toUtc(),
      ),
      SpeedRound(
        id: 'other-operation',
        learnerId: 'learner',
        operation: 'addition',
        digitMin: daily.digitMin,
        digitMax: daily.digitMax,
        limitMode: 'count',
        limitValue: 10,
        correctCount: 10,
        durationMs: 1111,
        createdAt: today.toUtc(),
      ),
      SpeedRound(
        id: 'other-day',
        learnerId: 'learner',
        operation: daily.operation,
        digitMin: daily.digitMin,
        digitMax: daily.digitMax,
        limitMode: 'count',
        limitValue: daily.limitValue,
        correctCount: 10,
        durationMs: 99999,
        createdAt: DateTime(2026, 11, 25, 9, 30).toUtc(),
      ),
      SpeedRound(
        id: 'speed-twenty',
        learnerId: 'learner',
        operation: daily.operation,
        digitMin: daily.digitMin,
        digitMax: daily.digitMax,
        limitMode: 'count',
        limitValue: daily.limitValue,
        correctCount: 20,
        durationMs: 20000,
        createdAt: today.toUtc(),
        source: 'speed',
      ),
      SpeedRound(
        id: 'timed',
        learnerId: 'learner',
        operation: daily.operation,
        digitMin: daily.digitMin,
        digitMax: daily.digitMax,
        limitMode: 'time',
        limitValue: 60,
        correctCount: 3,
        durationMs: 5000,
        createdAt: today.toUtc(),
      ),
    ];

    final finished = tallyDailyPractice(
      rounds: rounds,
      grade: grade,
      today: todayKey,
    );
    expect(finished.answered, daily.limitValue);
    expect(finished.correct, 16);
    expect(finished.durationMs, 40000);
    expect(finished.accuracyLabel, '80%');
    expect(dailyRoundStars(correct: 20, asked: 20), 3);
    expect(dailyRoundStars(correct: 19, asked: 20), 2);
    expect(dailyRoundStars(correct: 16, asked: 20), 2);
    expect(dailyRoundStars(correct: 12, asked: 20), 1);
    expect(dailyRoundStars(correct: 11, asked: 20), 0);
    expect(dailyRoundStars(correct: 0, asked: 0), 0);
    expect(bestDailyStars(rounds: rounds, grade: grade, today: todayKey), 2);
    expect(
      bestDailyStars(
        rounds: [
          rounds.first,
          SpeedRound(
            id: 'perfect',
            learnerId: 'learner',
            operation: daily.operation,
            digitMin: daily.digitMin,
            digitMax: daily.digitMax,
            limitMode: 'count',
            limitValue: daily.limitValue,
            correctCount: 20,
            durationMs: 30000,
            createdAt: today.toUtc(),
          ),
        ],
        grade: grade,
        today: todayKey,
      ),
      3,
    );

    final withOpen = tallyDailyPractice(
      rounds: rounds,
      grade: grade,
      today: todayKey,
      openAnswered: 5,
      openCorrect: 4,
      openDurationMs: 20000,
    );
    expect(withOpen.answered, daily.limitValue + 5);
    expect(withOpen.correct, 20);
    expect(withOpen.durationMs, 60000);
    expect(withOpen.accuracyLabel, '80%');

    expect(
      tallyDailyPractice(
        rounds: const [],
        grade: grade,
        today: todayKey,
      ).accuracyLabel,
      '—',
    );

    SessionSnapshot snap({
      required String module,
      required String day,
      required Map<String, Object?> payload,
    }) {
      return SessionSnapshot(
        learnerId: 'learner',
        module: module,
        trickId: null,
        localDate: day,
        payload: jsonEncode(payload),
        updatedAt: today.toUtc(),
      );
    }

    final open = openDailyPractice(
      snap(
        module: 'speed',
        day: todayKey,
        payload: {
          'done': false,
          'answered': 0,
          'correct': 0,
          'elapsedMs': 0,
          'config': daily.toJson(),
        },
      ),
      grade,
      todayKey,
    );
    expect(open, isNotNull);
    expect(
      tallyDailyPractice(
        rounds: const [],
        grade: grade,
        today: todayKey,
        openAnswered: open!.answered,
        openCorrect: open.correct,
        openDurationMs: open.durationMs,
      ).accuracyLabel,
      '—',
    );
    expect(
      openDailyPractice(
        snap(
          module: 'speed',
          day: todayKey,
          payload: {
            'done': true,
            'answered': 10,
            'correct': 10,
            'elapsedMs': 1000,
            'config': daily.toJson(),
          },
        ),
        grade,
        todayKey,
      ),
      isNull,
    );
    expect(
      openDailyPractice(
        snap(
          module: 'learn',
          day: todayKey,
          payload: {
            'done': false,
            'answered': 4,
            'correct': 4,
            'elapsedMs': 1000,
            'config': daily.toJson(),
          },
        ),
        grade,
        todayKey,
      ),
      isNull,
    );
  });

  test('wrong final opens the step check and a second submit is ignored', () {
    final item = makeTen(8, 7).copyWith(guided: false);
    var view = PracticeView.start(
      learnerId: 'learner',
      trickId: item.trickId,
      items: [item],
    );
    expect(view.phase, 'final');
    view = practiceKey(view, '1').view;
    view = practiceKey(view, '4').view;
    final missed = practiceSubmit(view);
    expect(missed.view.phase, 'locate');
    expect(missed.view.shownWrongFinal, '14');
    expect(missed.attempt, isNull);
    final locked = missed.view.copy(locked: true);
    final ignored = practiceSubmit(locked);
    expect(ignored.view.phase, 'locate');
    expect(ignored.attempt, isNull);
  });

  test('a correct step moves on without flashing correct', () {
    final item = makeTen(8, 7).copyWith(guided: true);
    var view = PracticeView.start(
      learnerId: 'learner',
      trickId: item.trickId,
      items: [item],
    );
    view = practiceKey(view, '2').view;
    final effect = practiceSubmit(view);
    expect(effect.wait, isFalse);
    expect(effect.attempt, isNull);
    expect(effect.view.mark, isNull);
    expect(effect.view.stepIndex, 1);
    expect(effect.view.draft, isEmpty);
    expect(effect.view.previousPrompt, isNull);
  });

  testWidgets('a long percent prompt stays complete on one line', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        home: const Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 358,
              child: EquationLine(prompt: r'10% of $180', value: ''),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.text(r'10% of $180'), findsOneWidget);
    expect(find.text('('), findsOneWidget);
    expect(find.text(')'), findsOneWidget);
  });

  testWidgets('the current and next problems stay on screen', (tester) async {
    answerByHandwriting = false;
    final semantics = tester.ensureSemantics();
    await tester.binding.setSurfaceSize(const Size(390, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        home: Scaffold(
          body: DrillBoard(
            title: '速算训练',
            onBack: () {},
            prompt: '8 + 7',
            value: '',
            onKey: (_) {},
            onSubmit: () {},
            previousPrompt: '6 + 6',
            previousAnswer: '12',
            previousCorrect: true,
            nextPrompt: '9 + 8',
            detail: const SizedBox(height: 800, child: Text('步骤很长')),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    final current = tester.getRect(find.text('8 + 7'));
    final next = tester.getRect(find.textContaining('9 + 8'));
    expect(current.top, greaterThanOrEqualTo(0));
    expect(next.top, greaterThan(current.top));
    expect(next.bottom, lessThan(640));
    final zero = tester.getCenter(
      find.descendant(of: find.byType(Keypad), matching: find.text('0')),
    );
    final submit = tester.getCenter(
      find.descendant(
        of: find.byType(Keypad),
        matching: find.byIcon(Icons.check),
      ),
    );
    expect(submit.dx, greaterThan(zero.dx));
    expect((submit.dy - zero.dy).abs(), lessThan(24));
    expect(find.text('删除'), findsNothing);
    expect(find.widgetWithText(FilledButton, '提交'), findsNothing);
    expect(find.text('123'), findsOneWidget);
    expect(find.byIcon(Icons.draw), findsOneWidget);
    final number = find.bySemanticsLabel('切换到数字键盘');
    final handwriting = find.bySemanticsLabel('切换到手写输入');
    expect(number, findsOneWidget);
    expect(handwriting, findsOneWidget);
    expect(tester.getSize(number), const Size(36, 36));
    expect(tester.getSize(handwriting), const Size(36, 36));
    final numberBox = tester.getRect(number);
    final handwritingBox = tester.getRect(handwriting);
    expect(handwritingBox.left - numberBox.right, 16);
    expect(handwritingBox.top, numberBox.top);
    final numberMaterial = tester.widget<Material>(
      find.descendant(of: number, matching: find.byType(Material)),
    );
    final handwritingMaterial = tester.widget<Material>(
      find.descendant(of: handwriting, matching: find.byType(Material)),
    );
    expect(numberMaterial.type, MaterialType.transparency);
    expect(numberMaterial.elevation, 0);
    expect(numberMaterial.shape, isNull);
    expect(handwritingMaterial.type, MaterialType.transparency);
    expect(handwritingMaterial.shape, isNull);
    final numberStyle = DefaultTextStyle.of(
      tester.element(find.text('123')),
    ).style;
    expect(numberStyle.fontSize, 16);
    expect(numberStyle.fontWeight, FontWeight.w600);
    expect(numberStyle.color, const Color(0xFF3E9B78));
    expect(tester.widget<Icon>(find.byIcon(Icons.draw)).size, 20);
    expect(
      IconTheme.of(tester.element(find.byIcon(Icons.draw))).color,
      const Color(0xFFA89888),
    );
    expect(find.byIcon(Icons.backspace_outlined), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('training can switch between numbers and handwriting', (
    tester,
  ) async {
    addTearDown(() => answerByHandwriting = false);
    answerByHandwriting = false;
    final semantics = tester.ensureSemantics();
    await tester.binding.setSurfaceSize(const Size(390, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        home: Scaffold(
          body: DrillBoard(
            title: '速算训练',
            onBack: () {},
            prompt: '8 + 7',
            value: '',
            onKey: (_) {},
            onReplace: (_) {},
            onSubmit: () {},
          ),
        ),
      ),
    );
    await tester.tap(find.bySemanticsLabel('切换到手写输入'));
    await tester.pump();
    expect(find.byType(Keypad), findsNothing);
    expect(find.byType(HandwritingPad), findsOneWidget);
    expect(find.byIcon(Icons.backspace_outlined), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(HandwritingPad),
        matching: find.byIcon(Icons.check),
      ),
      findsOneWidget,
    );
    await tester.tap(find.bySemanticsLabel('切换到数字键盘'));
    await tester.pump();
    expect(find.byType(Keypad), findsOneWidget);
    expect(find.byType(HandwritingPad), findsNothing);
    semantics.dispose();
  });

  testWidgets('handwriting asks a non-member to upgrade', (tester) async {
    addTearDown(() => answerByHandwriting = false);
    answerByHandwriting = false;
    final directory = await tester.runAsync(
      () => Directory.systemTemp.createTemp('stepmath-hand-vip'),
    );
    final store = HiveAppStore();
    addTearDown(() async {
      await tester.runAsync(() async {
        await store.close();
        if (directory != null && directory.existsSync()) {
          directory.deleteSync(recursive: true);
        }
      });
    });
    final app = await tester.runAsync(() async {
      await store.init(path: directory!.path);
      final catalog = Catalog.parse(
        await File('assets/tricks/catalog.json').readAsString(),
      );
      final app = AppController(store: store, catalog: catalog);
      await app.boot();
      expect(await app.signInAsGuest(), isNull);
      return app;
    });
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appProvider.overrideWith((ref) => app!)],
        child: MaterialApp(
          theme: buildTheme(Brightness.light),
          home: Scaffold(
            body: DrillBoard(
              title: '速算训练',
              onBack: () {},
              prompt: '8 + 7',
              value: '',
              onKey: (_) {},
              onReplace: (_) {},
              onSubmit: () {},
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.bySemanticsLabel('切换到手写输入'));
    await tester.pumpAndSettle();
    expect(find.text('请先升级到VIP会员使用手写输入。'), findsOneWidget);
    expect(find.text('会员升级'), findsOneWidget);
    expect(find.byType(HandwritingPad), findsNothing);
    expect(find.byType(Keypad), findsOneWidget);
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    semantics.dispose();
  });

  testWidgets('a member can switch to handwriting', (tester) async {
    addTearDown(() => answerByHandwriting = false);
    answerByHandwriting = false;
    final directory = await tester.runAsync(
      () => Directory.systemTemp.createTemp('stepmath-hand-member'),
    );
    final store = HiveAppStore();
    addTearDown(() async {
      await tester.runAsync(() async {
        await store.close();
        if (directory != null && directory.existsSync()) {
          directory.deleteSync(recursive: true);
        }
      });
    });
    final app = await tester.runAsync(() async {
      await store.init(path: directory!.path);
      final catalog = Catalog.parse(
        await File('assets/tricks/catalog.json').readAsString(),
      );
      final app = AppController(store: store, catalog: catalog);
      await app.boot();
      expect(await app.signInAsGuest(), isNull);
      app.settings = app.settings.copyWith(subscriptionActive: true);
      return app;
    });
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appProvider.overrideWith((ref) => app!)],
        child: MaterialApp(
          theme: buildTheme(Brightness.light),
          home: Scaffold(
            body: DrillBoard(
              title: '速算训练',
              onBack: () {},
              prompt: '8 + 7',
              value: '',
              onKey: (_) {},
              onReplace: (_) {},
              onSubmit: () {},
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.bySemanticsLabel('切换到手写输入'));
    await tester.pump();
    expect(find.byType(HandwritingPad), findsOneWidget);
    expect(find.text('请先升级到VIP会员使用手写输入。'), findsNothing);
    semantics.dispose();
  });

  testWidgets('the first problem already reserves the previous line', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    Future<void> show({String? previous}) {
      return tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(Brightness.light),
          home: Scaffold(
            body: DrillBoard(
              title: '每日一练',
              onBack: () {},
              prompt: '8 + 7',
              value: '',
              onKey: (_) {},
              onSubmit: () {},
              previousPrompt: previous,
              previousAnswer: previous == null ? null : '12',
              previousCorrect: previous == null ? null : true,
              nextPrompt: '9 + 8',
            ),
          ),
        ),
      );
    }

    await show();
    expect(find.textContaining('6 + 6'), findsNothing);
    final current = tester.getRect(find.text('8 + 7')).top;
    final next = tester.getRect(find.textContaining('9 + 8')).top;
    final keypad = tester.getRect(find.byType(Keypad)).top;
    await show(previous: '6 + 6');
    expect(find.textContaining('6 + 6'), findsOneWidget);
    expect(tester.getRect(find.text('8 + 7')).top, current);
    expect(tester.getRect(find.textContaining('9 + 8')).top, next);
    expect(tester.getRect(find.byType(Keypad)).top, keypad);
    expect(tester.takeException(), isNull);
  });

  test('the next problem keeps the previous result and its mark', () {
    final first = makeTen(8, 7).copyWith(guided: false);
    final second = makeTen(9, 8).copyWith(guided: false);
    var view = PracticeView.start(
      learnerId: 'learner',
      trickId: first.trickId,
      items: [first, second],
    );
    for (final digit in first.finalAnswer.split('')) {
      view = practiceKey(view, digit).view;
    }
    final submitted = practiceSubmit(view);
    final advanced = practiceAdvance(submitted.view);
    expect(advanced.view.index, 1);
    expect(advanced.view.previousPrompt, first.prompt);
    expect(advanced.view.previousAnswer, first.finalAnswer);
    expect(advanced.view.previousCorrect, isTrue);
    expect(advanced.view.current?.prompt, second.prompt);
  });

  test('a wrong speed answer waits for the report before the wrong book', () {
    final item = makeTen(8, 7).copyWith(guided: false);
    final started = SpeedView.start(
      learnerId: 'learner',
      grade: '1',
      config: speedDefault('1'),
      items: [item],
      previousBest: 0,
    );
    final keyed = speedKey(started, '1').view;
    final effect = speedSubmit(keyed);
    expect(effect.attempt!.bookWrong, isFalse);
    expect(effect.view.misses, hasLength(1));
    expect(effect.view.misses.single.userAnswer, '1');
    expect(effect.view.misses.single.correctAnswer, item.finalAnswer);
  });

  testWidgets('the training report lists correct, time, and wrong', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        home: const Scaffold(body: SizedBox.shrink()),
      ),
    );
    showTrainingReport(
      tester.element(find.byType(Scaffold)),
      correct: 8,
      wrong: 2,
      elapsed: '01:23',
      onSaveWrongs: () async {},
    );
    await tester.pumpAndSettle();
    expect(find.text('训练报告'), findsOneWidget);
    expect(find.textContaining('正确 8 题'), findsOneWidget);
    expect(find.textContaining('用时 01:23'), findsOneWidget);
    expect(find.textContaining('错误 2 题'), findsOneWidget);
    expect(find.textContaining('正确率 80%'), findsOneWidget);
    expect(find.text('加入错题本'), findsOneWidget);
    expect(find.text('一键加入错题本'), findsNothing);
    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isTrue);
    expect(find.text('再练一次'), findsNothing);
    expect(find.text('('), findsNothing);

    var saved = 0;
    bool? choice;
    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isFalse);
    await tester.tap(find.text('返回首页'));
    await tester.pumpAndSettle();
    expect(saved, 0);

    showTrainingReport(
      tester.element(find.byType(Scaffold)),
      correct: 8,
      wrong: 2,
      elapsed: '01:23',
      bookWrongs: false,
      onSaveWrongs: () async => saved++,
      onBookWrongs: (value) async => choice = value,
    );
    await tester.pumpAndSettle();
    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isFalse);
    await tester.tap(find.text('返回首页'));
    await tester.pumpAndSettle();
    expect(saved, 0);
    expect(choice, isFalse);

    showTrainingReport(
      tester.element(find.byType(Scaffold)),
      correct: 7,
      wrong: 3,
      elapsed: '02:00',
      onSaveWrongs: () async => saved++,
      onBookWrongs: (value) async => choice = value,
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('正确率 70%'), findsOneWidget);
    expect(find.text('再练一次'), findsOneWidget);
    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isTrue);
    await tester.tap(find.text('返回首页'));
    await tester.pumpAndSettle();
    expect(saved, 1);
    expect(choice, isTrue);
  });

  test('catalog acceptance items agree with the engine', () async {
    final raw = await rootBundle.loadString('assets/tricks/catalog.json');
    final catalog = Catalog.parse(raw);
    expect(catalog.tricks, hasLength(91));
    expect(catalog.tricks.every((trick) => trick.ready), isTrue);
    expect(catalog.byId('g1-make-10')?.title, 'Make 10');
    expect(avatarIdFor('maple', 'child-a'), 'maple');
    expect(avatarIdFor('nope', 'child-a'), avatarIdFor(null, 'child-a'));
    expect(
      avatarIdFor('photo:/tmp/child.png', 'child-a'),
      'photo:/tmp/child.png',
    );
    expect(isPhotoAvatar('photo:'), isFalse);
    expect(kidAvatarIds, hasLength(12));
    expect(animalAvatarIds, hasLength(12));
    expect(learnerAvatarIds, hasLength(24));
    expect(learnerAvatarIds.toSet(), hasLength(24));
    expect(learnerAvatarIds, containsAll(animalAvatarIds));
  });

  test('boot lands on home and finishes under three seconds', () async {
    final directory = await Directory.systemTemp.createTemp('stepmath-boot');
    final store = HiveAppStore();
    final catalog = Catalog.parse(
      await File('assets/tricks/catalog.json').readAsString(),
    );
    final started = Stopwatch()..start();
    await store.init(path: directory.path);
    final app = AppController(store: store, catalog: catalog);
    await app.boot();
    started.stop();
    expect(app.ready, isTrue);
    expect(app.bootError, isNull);
    expect(app.openLocation(), '/sign-in');
    expect(app.redirect('/child'), '/sign-in');
    expect(app.redirect('/sign-in'), isNull);
    expect(await app.signInAsGuest(), isNull);
    expect(app.openLocation(), '/child');
    expect(app.redirect('/child'), isNull);
    expect(started.elapsedMilliseconds, lessThan(3000));
    await store.ensureFull();
    await store.close();
    await directory.delete(recursive: true);
  });

  test(
    'a parent can sign in with a provider and then delete the account',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'stepmath-account',
      );
      final store = HiveAppStore();
      await store.init(path: directory.path);
      final catalog = Catalog.parse(
        await File('assets/tricks/catalog.json').readAsString(),
      );
      final app = AppController(store: store, catalog: catalog);
      await app.boot();
      expect(
        await app.signInWithIdentity(
          provider: 'google',
          subject: 'google-user-1',
          email: 'ada@example.com',
          name: 'Ada',
        ),
        isNull,
      );
      expect(app.settings.signedIn, isTrue);
      expect(app.settings.accountProvider, 'google');
      expect(
        await app.signInWithIdentity(
          provider: 'google',
          subject: 'google-user-9',
          email: 'other@example.com',
        ),
        app.copy.accountAlreadyOnDevice,
      );
      await app.signOut();
      expect(
        await app.signInWithIdentity(
          provider: 'google',
          subject: 'google-user-2',
          email: 'other@example.com',
          name: 'Other',
        ),
        isNull,
      );
      expect(app.settings.signedIn, isTrue);
      expect(app.settings.accountSubject, 'google-user-2');
      expect(app.settings.accountEmail, 'other@example.com');
      expect(app.settings.accountName, 'Other');
      expect(await app.deleteAccount(), isTrue);
      expect(app.settings.signedIn, isFalse);
      expect(app.settings.accountSubject, isNull);
      expect(app.settings.accountEmail, isNull);
      await store.close();
      await directory.delete(recursive: true);
    },
  );

  test('a guest can switch to Google and keep local children', () async {
    final directory = await Directory.systemTemp.createTemp(
      'stepmath-guest-upgrade',
    );
    final store = HiveAppStore();
    await store.init(path: directory.path);
    final catalog = Catalog.parse(
      await File('assets/tricks/catalog.json').readAsString(),
    );
    final app = AppController(store: store, catalog: catalog);
    await app.boot();
    expect(await app.signInAsGuest(), isNull);
    expect(await app.createLearner(name: 'Ava', grade: '1'), isNull);
    final childId = app.learners.single.id;
    await app.signOut();
    expect(
      await app.signInWithIdentity(
        provider: 'google',
        subject: 'google-from-guest',
        email: 'parent@example.com',
        name: 'Parent',
      ),
      isNull,
    );
    expect(app.settings.accountProvider, 'google');
    expect(app.settings.accountSubject, 'google-from-guest');
    expect(app.learners, hasLength(1));
    expect(app.learners.single.id, childId);
    expect(app.learners.single.displayName, 'Ava');
    await store.close();
    await directory.delete(recursive: true);
  });

  test('store ignores a second submit and keeps learners apart', () async {
    final directory = await Directory.systemTemp.createTemp('stepmath');
    final store = HiveAppStore();
    await store.init(path: directory.path);
    final now = DateTime.utc(2026, 11, 19);
    final learner = Learner(
      id: 'child-a',
      displayName: 'Ava',
      grade: '1',
      isGuest: false,
      streakCount: 0,
      lastPracticeDate: null,
      streakSkipWeek: null,
      streakSkipUsed: false,
      favorites: const [],
      seenLessons: const {},
      streakNotice: null,
      createdAt: now,
      updatedAt: now,
    );
    await store.saveLearner(learner);
    final attempt = Attempt(
      id: 'attempt-1',
      learnerId: 'child-a',
      trickId: 'g1-make-10',
      prompt: '8 + 7',
      userAnswer: '15',
      correctAnswer: '15',
      correct: true,
      failedStep: null,
      mode: 'final',
      createdAt: now,
    );
    await store.putAttempt(attempt);
    await store.putAttempt(attempt);
    expect(await store.attempts('child-a'), hasLength(1));
    store.setSession(childMode: true, learnerId: 'child-a');
    await expectLater(store.attempts('child-b'), throwsStateError);
    store.setSession(childMode: false, learnerId: null);
    await store.wipe();
    expect(await store.readLearners(), isEmpty);
    expect((await store.readSettings()).telemetryEnabled, isFalse);
    await store.close();
    await directory.delete(recursive: true);
  });

  test(
    'clearing learning records keeps the children and the account',
    () async {
      final directory = await Directory.systemTemp.createTemp('stepmath-clear');
      final store = HiveAppStore();
      await store.init(path: directory.path);
      final now = DateTime.now().toUtc();
      final learner = Learner(
        id: 'child-a',
        displayName: 'Ava',
        grade: '1',
        isGuest: false,
        streakCount: 4,
        lastPracticeDate: '2026-11-19',
        streakSkipWeek: '2026-W47',
        streakSkipUsed: true,
        favorites: const ['g1-make-10'],
        seenLessons: const {'g1-make-10': '1'},
        streakNotice: 'kept',
        createdAt: now,
        updatedAt: now,
      );
      await store.saveLearner(learner);
      await store.putAttempt(
        Attempt(
          id: 'attempt-1',
          learnerId: 'child-a',
          trickId: 'g1-make-10',
          prompt: '8 + 7',
          userAnswer: '14',
          correctAnswer: '15',
          correct: false,
          failedStep: null,
          mode: 'final',
          createdAt: now,
        ),
      );
      await store.putWrong(
        WrongItem(
          id: 'wrong-1',
          learnerId: 'child-a',
          attemptId: 'attempt-1',
          trickId: 'g1-make-10',
          prompt: '8 + 7',
          userAnswer: '14',
          correctAnswer: '15',
          failedStep: null,
          stepsJson: '[]',
          reviewedOk: false,
          createdAt: now,
          updatedAt: now,
        ),
      );
      final settings = (await store.readSettings()).copyWith(
        signedIn: true,
        accountName: 'Parent',
      );
      await store.saveSettings(settings);
      await store.clearLearningRecords();
      final kept = await store.readLearners();
      expect(kept, hasLength(1));
      expect(kept.single.displayName, 'Ava');
      expect(kept.single.grade, '1');
      expect(kept.single.streakCount, 0);
      expect(kept.single.lastPracticeDate, isNull);
      expect(kept.single.streakSkipWeek, isNull);
      expect(kept.single.streakSkipUsed, isFalse);
      expect(kept.single.seenLessons, isEmpty);
      expect(kept.single.streakNotice, isNull);
      expect(kept.single.favorites, ['g1-make-10']);
      expect(await store.attempts('child-a'), isEmpty);
      expect(await store.wrongs('child-a'), isEmpty);
      final saved = await store.readSettings();
      expect(saved.signedIn, isTrue);
      expect(saved.accountName, 'Parent');
      await store.close();
      await directory.delete(recursive: true);
    },
  );

  testWidgets('clear data confirm keeps both actions on one row', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showConfirm(
                context,
                title: '清除数据',
                body: '这会删除本机上所有孩子的学习记录和错题。孩子和账号会保留。',
                confirm: '清除数据',
                cancel: '取消',
                destructive: true,
                compact: true,
              ),
              child: const Text('open-clear'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open-clear'));
    await tester.pumpAndSettle();
    final cancel = tester.getRect(find.widgetWithText(FilledButton, '取消'));
    final clear = tester.getRect(find.widgetWithText(FilledButton, '清除数据'));
    expect(cancel.top, closeTo(clear.top, 1));
    expect(clear.left, greaterThan(cancel.right));
    expect((cancel.width - clear.width).abs(), lessThan(2));
    expect(cancel.height, greaterThanOrEqualTo(48));
    expect(clear.height, greaterThanOrEqualTo(48));
    expect(find.text('这会删除本机上所有孩子的学习记录和错题。孩子和账号会保留。'), findsOneWidget);
  });

  testWidgets('the home card shows the learner name and one-line actions', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final directory = await tester.runAsync(
      () => Directory.systemTemp.createTemp('stepmath-home'),
    );
    final store = HiveAppStore();
    addTearDown(() async {
      await tester.runAsync(() async {
        await store.close();
        if (directory != null && directory.existsSync()) {
          directory.deleteSync(recursive: true);
        }
      });
    });
    final app = await tester.runAsync(() async {
      await store.init(path: directory!.path);
      final catalog = Catalog.parse(
        await File('assets/tricks/catalog.json').readAsString(),
      );
      final app = AppController(store: store, catalog: catalog);
      await app.boot();
      expect(await app.signInAsGuest(), isNull);
      expect(await app.createLearner(name: '小米', grade: '1'), isNull);
      app.settings = app.settings.copyWith(subscriptionActive: true);
      return app;
    });
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const ChildHomePage()),
        GoRoute(
          path: '/photo-grade/:learnerId',
          builder: (_, state) =>
              Text('photo ${state.pathParameters['learnerId']}'),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appProvider.overrideWith((ref) => app!)],
        child: MaterialApp.router(
          theme: buildTheme(Brightness.light),
          routerConfig: router,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    final name = tester.getRect(find.text('小米'));
    final grade = tester.getRect(find.text('一年级'));
    final streak = tester.getRect(find.text('0天'));
    final avatar = tester.getRect(find.byType(ChildAvatar).first);
    final nameStyle = tester.widget<Text>(find.text('小米')).style;
    final gradeStyle = tester.widget<Text>(find.text('一年级')).style;
    final streakStyle = tester.widget<Text>(find.text('0天')).style;
    expect(name.width, greaterThan(20));
    expect(name.left, greaterThan(avatar.right - 1));
    expect(name.bottom, lessThanOrEqualTo(grade.top + 1));
    expect(gradeStyle?.fontSize, lessThan(nameStyle?.fontSize ?? 20));
    expect(streakStyle?.fontSize, gradeStyle?.fontSize);
    expect(streak.left, greaterThan(name.right));
    expect((streak.bottom - grade.bottom).abs(), lessThan(2));
    final streakBox = tester.widget<DecoratedBox>(
      find
          .ancestor(of: find.text('0天'), matching: find.byType(DecoratedBox))
          .first,
    );
    expect(
      (streakBox.decoration as BoxDecoration).color,
      isNot(const Color(0xFFFFF4CC)),
    );
    final records = tester.getRect(find.text('记录'));
    final mistakes = tester.getRect(find.text('错题'));
    final check = tester.getRect(find.text('批改'));
    expect(records.top, greaterThan(avatar.bottom));
    expect((records.top - mistakes.top).abs(), lessThan(2));
    expect((mistakes.top - check.top).abs(), lessThan(2));
    expect(records.height, lessThan(22));
    expect(mistakes.height, lessThan(22));
    expect(check.height, lessThan(22));
    expect(tester.widget<Text>(find.text('记录')).maxLines, 1);
    expect(tester.widget<Text>(find.text('错题')).maxLines, 1);
    expect(tester.widget<Text>(find.text('批改')).maxLines, 1);
    expect(check.right - records.left, greaterThan(240));
    await tester.tap(find.text('批改'));
    await tester.pumpAndSettle();
    expect(find.text('请先升级到VIP会员使用拍照批改。'), findsNothing);
    expect(find.text('photo ${app!.learners.single.id}'), findsOneWidget);
    router.pop();
    await tester.pumpAndSettle();
    final recordsTap = tester.getSize(
      find.ancestor(of: find.text('记录'), matching: find.byType(InkWell)).first,
    );
    expect(recordsTap.height, greaterThanOrEqualTo(48));
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -400),
    );
    await tester.pumpAndSettle();
    final foldedName = tester.getRect(find.text('小米'));
    final foldedGrade = tester.getRect(find.text('一年级'));
    expect(foldedGrade.left, greaterThan(foldedName.right - 1));
    expect((foldedGrade.center.dy - foldedName.center.dy).abs(), lessThan(8));
  });

  testWidgets('sign-in offers Google, Apple, and guest', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    Future<void> show(TargetPlatform platform) {
      return tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: buildTheme(Brightness.light).copyWith(platform: platform),
            themeAnimationDuration: Duration.zero,
            home: const SignInPage(),
          ),
        ),
      );
    }

    await show(TargetPlatform.android);
    await tester.pump(const Duration(milliseconds: 300));
    final headline = tester.widget<Text>(find.text('来练习口算吧！'));
    expect(headline.textAlign, TextAlign.center);
    expect(find.text('使用 Google 继续'), findsOneWidget);
    expect(find.text('使用 Apple 继续'), findsNothing);
    expect(find.text('or'), findsNothing);
    expect(find.text('以访客练习'), findsOneWidget);
    expect(find.text('每个孩子的信息都留在这台设备上。我们不收集孩子的私人信息。'), findsOneWidget);
    expect(find.text('隐私政策'), findsOneWidget);
    expect(find.text('服务条款'), findsOneWidget);
    expect(find.text('Continue with Google'), findsNothing);
    expect(find.text('Continue with Apple'), findsNothing);

    await show(TargetPlatform.iOS);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('来练习口算吧！'), findsOneWidget);
    expect(find.text('使用 Google 继续'), findsNothing);
    expect(find.text('使用 Apple 继续'), findsOneWidget);
    expect(find.text('or'), findsNothing);
    expect(find.text('以访客练习'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a sign-in note does not move the login buttons', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    Future<void> show({String? note}) {
      return tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: buildTheme(
              Brightness.light,
            ).copyWith(platform: TargetPlatform.android),
            themeAnimationDuration: Duration.zero,
            home: SignInPage(key: ValueKey(note), initialNote: note),
          ),
        ),
      );
    }

    await show();
    await tester.pump(const Duration(milliseconds: 300));
    final google = tester.getRect(find.text('使用 Google 继续'));
    final guest = tester.getRect(find.text('以访客练习'));
    await show(note: '这台手机没有 Google 服务。请先安装 GMS。');
    await tester.pump();
    expect(find.text('这台手机没有 Google 服务。请先安装 GMS。'), findsOneWidget);
    final note = tester.getRect(find.text('这台手机没有 Google 服务。请先安装 GMS。'));
    expect(tester.getRect(find.text('使用 Google 继续')).top, google.top);
    expect(tester.getRect(find.text('以访客练习')).top, guest.top);
    expect(note.top, greaterThan(guest.bottom));
    expect(note.height, greaterThan(10));
  });

  test('login failures name the cause', () {
    const zh = Copy('zh');
    const en = Copy('en');
    expect(
      loginFailureMessage(
        zh,
        const GoogleServicesException(1),
        provider: 'google',
      ),
      '这台手机没有 Google 服务。请先安装 GMS。',
    );
    expect(
      loginFailureMessage(
        zh,
        const GoogleServicesException(3),
        provider: 'google',
      ),
      'Google 服务已关闭。请先在系统设置里打开。',
    );
    expect(
      loginFailureMessage(
        zh,
        const GoogleServicesException(2),
        provider: 'google',
      ),
      'Google 服务需要更新。请先更新后再登录。',
    );
    expect(
      loginFailureMessage(
        en,
        const GoogleServicesException(1),
        provider: 'google',
      ),
      'This phone has no Google Play services. Install GMS first.',
    );
    expect(
      loginFailureMessage(
        zh,
        PlatformException(
          code: 'sign_in_failed',
          message: 'com.google.android.gms.common.api.ApiException: 12500:',
        ),
        provider: 'google',
      ),
      '使用 Google 登录没有完成。请再试一次。',
    );
    expect(
      loginFailureMessage(
        zh,
        PlatformException(
          code: 'sign_in_failed',
          message: 'com.google.android.gms.common.api.ApiException: 1:',
        ),
        provider: 'google',
      ),
      '这台手机没有 Google 服务。请先安装 GMS。',
    );
    expect(
      loginFailureMessage(
        zh,
        PlatformException(code: 'network_error'),
        provider: 'google',
      ),
      '网络不通。连上网络后再试。',
    );
    expect(
      loginFailureMessage(
        zh,
        PlatformException(code: 'sign_in_required'),
        provider: 'google',
      ),
      '请先在系统里登录一个 Google 账号。',
    );
    expect(
      loginFailureMessage(
        zh,
        const SignInWithAppleAuthorizationException(
          code: AuthorizationErrorCode.notInteractive,
          message: 'not interactive',
        ),
        provider: 'apple',
      ),
      '请先在系统设置里登录 Apple ID。',
    );
    expect(
      loginFailureMessage(
        zh,
        const SignInWithAppleAuthorizationException(
          code: AuthorizationErrorCode.notHandled,
          message: 'not handled',
        ),
        provider: 'apple',
      ),
      '这台设备不能使用 Apple 登录。',
    );
    expect(
      loginFailureMessage(
        zh,
        const SignInWithAppleAuthorizationException(
          code: AuthorizationErrorCode.failed,
          message: 'failed',
        ),
        provider: 'apple',
      ),
      '使用 Apple 登录没有完成。请再试一次。',
    );
    expect(
      loginFailureMessage(zh, StateError('save'), provider: 'guest'),
      '以访客练习没有完成。请再试一次。',
    );
    expect(
      shownSignInResult(zh, en.couldNotSave, provider: 'google'),
      zh.signInSaveFailed,
    );
    expect(
      shownSignInResult(zh, en.accountAlreadyOnDevice, provider: 'google'),
      zh.signInAccountExists,
    );
  });

  test(
    'a local guest signs in on this device and a child can open it',
    () async {
      final directory = await Directory.systemTemp.createTemp('stepmath-login');
      final store = HiveAppStore();
      await store.init(path: directory.path);
      final catalog = Catalog.parse(
        File('assets/tricks/catalog.json').readAsStringSync(),
      );
      final app = AppController(store: store, catalog: catalog);
      await app.boot();
      expect(await app.signInAsGuest(), isNull);
      expect(app.settings.signedIn, isTrue);
      expect(app.settings.accountProvider, 'guest');
      expect(app.settings.accountName, app.copy.localGuest);
      final subject = app.settings.accountSubject;
      expect(
        await app.createLearner(name: '访客', grade: '1', guest: true),
        isNull,
      );
      final childId = app.learners.single.id;
      await app.signOut();
      expect(app.settings.signedIn, isFalse);
      expect(await app.signInAsGuest(), isNull);
      expect(app.settings.accountSubject, subject);
      expect(app.settings.accountProvider, 'guest');
      expect(app.learners.single.id, childId);
      expect(
        await app.signInWithIdentity(
          provider: 'google',
          subject: 'someone-else',
        ),
        isNull,
      );
      expect(app.settings.accountProvider, 'google');
      expect(app.settings.accountSubject, 'someone-else');
      expect(app.learners.single.id, childId);
      await app.enterChild(app.learners.single.id);
      expect(app.redirect('/sign-in'), isNull);
      expect(app.redirect('/terms'), isNull);
      expect(app.redirect('/settings/privacy'), isNull);
      expect(app.redirect('/about'), isNull);
      expect(app.redirect('/settings'), '/child');
      await store.close();
      await directory.delete(recursive: true);
    },
  );

  testWidgets('terms, privacy, and about open the site pages', (tester) async {
    final router = GoRouter(
      initialLocation: '/settings',
      routes: [
        GoRoute(path: '/terms', builder: (_, _) => const TermsPage()),
        GoRoute(
          path: '/settings/privacy',
          builder: (_, _) => const PrivacyPage(),
        ),
        GoRoute(path: '/about', builder: (_, _) => const AboutPage()),
        GoRoute(path: '/sign-in', builder: (_, _) => const Text('sign-in')),
        GoRoute(path: '/settings', builder: (_, _) => const Text('settings')),
        GoRoute(path: '/prefs', builder: (_, _) => const Text('prefs')),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        theme: buildTheme(Brightness.light),
        routerConfig: router,
      ),
    );
    await tester.pumpAndSettle();

    router.push('/terms');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(TermsPage), findsOneWidget);
    await tester.tap(find.byTooltip('返回'));
    await tester.pumpAndSettle();
    expect(find.text('settings'), findsOneWidget);
    expect(find.byType(TermsPage), findsNothing);

    router.push('/settings/privacy');
    await tester.pumpAndSettle();
    expect(find.byType(PrivacyPage), findsOneWidget);
    await tester.tap(find.byTooltip('返回'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('settings'), findsOneWidget);
    expect(find.byType(PrivacyPage), findsNothing);

    router.push('/about');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(AboutPage), findsOneWidget);
    expect(find.text('关于我们'), findsOneWidget);
    await tester.tap(find.byTooltip('返回'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('settings'), findsOneWidget);
    expect(find.byType(AboutPage), findsNothing);
  });

  test('finishing practice keeps the other children on screen', () async {
    final directory = await Directory.systemTemp.createTemp('stepmath-keep');
    final store = HiveAppStore();
    await store.init(path: directory.path);
    final catalog = Catalog.parse(
      File('assets/tricks/catalog.json').readAsStringSync(),
    );
    final app = AppController(store: store, catalog: catalog);
    await app.boot();
    expect(
      await app.signInWithIdentity(
        provider: 'google',
        subject: 'google-keep',
        name: 'Ada',
      ),
      isNull,
    );
    for (final name in ['Ava', 'Ben', 'Cleo']) {
      expect(await app.createLearner(name: name, grade: '1'), isNull);
    }
    final ava = app.learners.firstWhere(
      (learner) => learner.displayName == 'Ava',
    );
    await app.enterChild(ava.id);
    await app.finishRound(ava.id);
    expect(app.learners.map((learner) => learner.displayName), [
      'Ava',
      'Ben',
      'Cleo',
    ]);
    store.setSession(childMode: false, learnerId: null);
    final stored = await store.readLearners();
    expect(stored.map((learner) => learner.displayName), [
      'Ava',
      'Ben',
      'Cleo',
    ]);
    await store.close();
    await directory.delete(recursive: true);
  });

  test('a guest keeps one child and Google keeps three', () async {
    final directory = await Directory.systemTemp.createTemp('stepmath-cap');
    final store = HiveAppStore();
    await store.init(path: directory.path);
    final catalog = Catalog.parse(
      File('assets/tricks/catalog.json').readAsStringSync(),
    );
    final guest = AppController(store: store, catalog: catalog);
    await guest.boot();
    expect(await guest.signInAsGuest(), isNull);
    expect(await guest.createLearner(name: 'Ava', grade: '1'), isNull);
    expect(await guest.createLearner(name: 'Ben', grade: '1'), isNotNull);
    expect(guest.learners, hasLength(1));
    await store.close();
    await directory.delete(recursive: true);

    final other = await Directory.systemTemp.createTemp('stepmath-cap-google');
    final googleStore = HiveAppStore();
    await googleStore.init(path: other.path);
    final google = AppController(store: googleStore, catalog: catalog);
    await google.boot();
    expect(
      await google.signInWithIdentity(
        provider: 'google',
        subject: 'google-1',
        name: 'Ada',
      ),
      isNull,
    );
    for (final name in ['Ava', 'Ben', 'Cleo']) {
      expect(await google.createLearner(name: name, grade: '1'), isNull);
    }
    expect(await google.createLearner(name: 'Dee', grade: '1'), isNotNull);
    expect(google.learners, hasLength(3));
    final ava = google.learners.firstWhere(
      (learner) => learner.displayName == 'Ava',
    );
    await google.enterChild(ava.id);
    expect(
      await google.updateLearner(
        id: ava.id,
        name: 'Ava B',
        grade: '3',
        avatar: 'fox',
      ),
      isNull,
    );
    expect(google.learnerById(ava.id)?.displayName, 'Ava B');
    expect(google.learnerById(ava.id)?.grade, '3');
    expect(google.learnerById(ava.id)?.avatar, 'fox');
    expect(google.activeLearnerId, ava.id);
    final ben = google.learners.firstWhere(
      (learner) => learner.displayName == 'Ben',
    );
    expect(
      await google.updateLearner(id: ben.id, name: 'Ben B', grade: '2'),
      isNull,
    );
    expect(google.learnerById(ben.id)?.displayName, 'Ben B');
    expect(google.activeLearnerId, ava.id);
    expect(google.redirect('/learner/edit/${ben.id}'), isNull);
    await googleStore.close();
    await other.delete(recursive: true);
  });

  test('a guest session can add a learner without a parent code', () async {
    final directory = await Directory.systemTemp.createTemp('stepmath-guest');
    final store = HiveAppStore();
    await store.init(path: directory.path);
    final catalog = Catalog.parse(
      File('assets/tricks/catalog.json').readAsStringSync(),
    );
    final app = AppController(store: store, catalog: catalog);
    await app.boot();
    expect(
      await app.createLearner(name: '访客', grade: '1', guest: true),
      isNull,
    );
    await app.enterChild(app.learners.single.id);
    expect(await app.createLearner(name: 'Mia', grade: '2'), isNull);
    expect(app.learners.map((learner) => learner.displayName), ['访客', 'Mia']);
    await store.close();
    await directory.delete(recursive: true);
  });

  test('the interface language follows the system', () {
    expect(interfaceLanguageCode(const Locale('zh')), 'zh');
    expect(interfaceLanguageCode(const Locale('zh', 'CN')), 'zh');
    expect(
      interfaceLanguageCode(
        const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
      ),
      'zh',
    );
    expect(interfaceLanguageCode(const Locale('en', 'US')), 'en');
    expect(interfaceLanguageCode(const Locale('en', 'GB')), 'en');
    expect(interfaceLanguageCode(const Locale('fr', 'FR')), 'en');
    expect(interfaceLanguageCode(null), 'en');
  });

  test('a problem is spoken in the system language', () {
    expect(spokenPrompt('8 + 7'), '八加七');
    expect(spokenPrompt('12 − 5'), '十二减五');
    expect(spokenPrompt('6 × 4'), '六乘四');
    expect(spokenPrompt('20 ÷ 4'), '二十除以四');
    expect(spokenPrompt('15²'), '十五的平方');
    expect(spokenPrompt('8 + ? = 10'), '八加几等于十');
    expect(spokenPrompt('10% of \$80'), '八十美元的百分之十');
    expect(spokenPrompt('8 + 7', language: 'en'), 'eight plus seven');
    expect(
      spokenPrompt('10% of \$80', language: 'en'),
      'ten percent of eighty dollars',
    );
    expect(ttsLanguageTag('zh'), 'zh-CN');
    expect(ttsLanguageTag('zh', countryCode: 'TW'), 'zh-TW');
    expect(ttsLanguageTag('en', countryCode: 'GB'), 'en-GB');
    expect(ttsLanguageTag('en', countryCode: 'US'), 'en-US');
  });

  testWidgets('a trick lesson shows its name at the top', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        home: PageFrame(
          title: '3 的乘法',
          showTitle: true,
          leading: IconButton(
            onPressed: () {},
            icon: const Icon(Icons.arrow_back),
          ),
          actions: [
            IconButton(
              onPressed: () {},
              icon: const Icon(Icons.bookmark_border),
            ),
          ],
          body: const Text('步骤'),
        ),
      ),
    );
    expect(find.text('3 的乘法'), findsOneWidget);
  });

  testWidgets('a fraction stands with the numerator over a bar', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: MathText(text: '1/2 + 3/5')),
      ),
    );
    expect(find.text('1/2'), findsNothing);
    expect(find.text('3/5'), findsNothing);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    final numerator = tester.getTopLeft(find.text('1')).dy;
    final denominator = tester.getTopLeft(find.text('2')).dy;
    expect(denominator, greaterThan(numerator));
  });

  testWidgets('fraction sums offer a bar key', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        home: Scaffold(
          body: Keypad(fraction: true, onKey: (_) {}, onSubmit: () {}),
        ),
      ),
    );
    expect(find.text('—'), findsOneWidget);
    expect(find.text('，'), findsNothing);
    expect(find.text('.'), findsNothing);
  });

  testWidgets('the answer parentheses show the fraction', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        home: const Scaffold(body: AnswerReadout(value: '3/5')),
      ),
    );
    expect(find.text('3/5'), findsNothing);
    expect(find.text('('), findsOneWidget);
    expect(find.text(')'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('5')).dy,
      greaterThan(tester.getTopLeft(find.text('3')).dy),
    );
  });

  testWidgets('a trick lesson shows steps as pictures', (tester) async {
    const trick = Trick(
      id: 'g1-make-10',
      grade: '1',
      operation: 'addition',
      title: '凑十法',
      appliesWhen: '两位数相加，和超过 10。',
      notWhen: '和 ≤ 10。',
      steps: [
        LessonStep(1, '先到 10', '看还差几到 10。'),
        LessonStep(2, '拆开', '从另一个数里拿走。'),
        LessonStep(3, '加上剩余', '10 + 剩余。'),
      ],
      example: LessonExample(
        '8 + 7',
        [ExamplePiece('8', 1), ExamplePiece(' + ', 0), ExamplePiece('7', 2)],
        [
          ExampleNote(1, '8 还差 2'),
          ExampleNote(2, '7 剩 5'),
          ExampleNote(3, '10 + 5 = 15'),
        ],
      ),
      shortRange: '第一个是 8/9',
      standardRange: '2–9，和 > 10',
      ready: true,
      blockReason: null,
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        home: const Scaffold(
          body: SingleChildScrollView(child: TrickLessonGuide(trick: trick)),
        ),
      ),
    );
    expect(find.text('Step 1：'), findsOneWidget);
    expect(find.text('先到 10'), findsOneWidget);
    expect(find.text('8 还差 2'), findsOneWidget);
    expect(find.text('10 + 5 = 15'), findsOneWidget);
    expect(find.text('看还差几到 10。'), findsNothing);
    expect(find.text('两位数相加，和超过 10。'), findsNothing);
    expect(find.text('和 ≤ 10。'), findsNothing);
    expect(
      tester.getTopLeft(find.text('8 还差 2')).dy,
      greaterThan(tester.getTopLeft(find.textContaining('先到 10')).dy),
    );
  });

  testWidgets('avatar choices list every picture and a photo button', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    String? choice;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        home: Scaffold(
          body: Builder(
            builder: (context) {
              return TextButton(
                onPressed: () async {
                  choice = await showChildAvatarChoices(
                    context,
                    selected: 'sunny',
                  );
                },
                child: const Text('open'),
              );
            },
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('选择头像'), findsOneWidget);
    expect(find.text('动物'), findsNothing);
    expect(find.text('孩子'), findsNothing);
    expect(find.byType(ChildAvatar), findsNWidgets(learnerAvatarIds.length));
    expect(find.text('拍照'), findsOneWidget);
    expect(find.text('相册'), findsOneWidget);
    await tester.tap(find.text('相册'));
    await tester.pumpAndSettle();
    expect(choice, childAvatarGallery);
  });

  test('empty child guide opens Me unless configured to add', () {
    expect(addChildGuideLocation(), '/prefs');
    expect(addChildGuideLocation(AddChildGuideDestination.add), '/learner/new');
    for (final path in ['/child', '/tricks', '/report']) {
      expect(
        showAddChildGuide(
          ready: true,
          signedIn: true,
          hasLearner: false,
          path: path,
        ),
        isTrue,
        reason: path,
      );
    }
    for (final path in ['/prefs', '/account', '/review', '/tricks/make-10']) {
      expect(
        showAddChildGuide(
          ready: true,
          signedIn: true,
          hasLearner: false,
          path: path,
        ),
        isFalse,
        reason: path,
      );
    }
  });

  testWidgets('add-child guide sits in the middle of the screen', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        home: Scaffold(
          body: Stack(
            children: [
              const SizedBox.expand(),
              Center(child: AddChildGuideBar(onTap: () => taps += 1)),
            ],
          ),
        ),
      ),
    );
    expect(find.text('请先添加孩子'), findsOneWidget);
    final bar = tester.getRect(find.text('请先添加孩子'));
    expect(bar.center.dx, closeTo(195, 12));
    expect(bar.center.dy, closeTo(422, 24));
    await tester.tap(find.text('请先添加孩子'));
    expect(taps, 1);
  });

  testWidgets('mistake overview card keeps identity in one row', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        home: const Scaffold(
          body: ErrorOverviewCard(
            avatarId: 'sunny',
            name: '小米',
            gradeLabel: '一年级',
            fixed: 4,
            total: 20,
            rate: 20,
          ),
        ),
      ),
    );
    expect(find.text('小米'), findsOneWidget);
    expect(find.text('一年级'), findsOneWidget);
    final nameStyle = tester.widget<Text>(find.text('小米')).style;
    final gradeStyle = tester.widget<Text>(find.text('一年级')).style;
    expect(gradeStyle?.fontSize, 12);
    final gradeBox = tester.widget<DecoratedBox>(
      find
          .ancestor(of: find.text('一年级'), matching: find.byType(DecoratedBox))
          .first,
    );
    final gradeDecoration = gradeBox.decoration as BoxDecoration;
    expect(gradeDecoration.color, const Color(0xFFFFE6D2));
    expect(gradeDecoration.borderRadius, BorderRadius.circular(AppSpace.rPill));
    expect(find.text('已修正/总错题'), findsOneWidget);
    expect(find.text('4 / 20'), findsOneWidget);
    expect(find.text('20%'), findsOneWidget);
    expect(find.text('修复正确率'), findsOneWidget);
    expect(
      tester.widget<Text>(find.text('4 / 20')).style?.color,
      const Color(0xFF3E9B78),
    );
    expect(
      tester.getCenter(find.byType(ChildAvatar)).dx,
      lessThan(tester.getCenter(find.text('小米')).dx),
    );
    expect(
      (tester.getCenter(find.byType(ChildAvatar)).dy -
              tester.getCenter(find.text('小米')).dy)
          .abs(),
      lessThan(2),
    );
    expect(
      tester.getCenter(find.text('小米')).dx,
      lessThan(tester.getCenter(find.text('一年级')).dx),
    );
    expect(
      tester.getTopLeft(find.text('已修正/总错题')).dy,
      greaterThan(tester.getBottomLeft(find.text('小米')).dy),
    );
    final numberSize = tester.widget<Text>(find.text('4 / 20')).style?.fontSize;
    final labelSize = tester.widget<Text>(find.text('已修正/总错题')).style?.fontSize;
    expect(numberSize, greaterThan(labelSize ?? 0));
    expect(numberSize, greaterThan(nameStyle?.fontSize ?? 20));
    expect(
      tester.getTopLeft(find.text('4 / 20')).dy,
      greaterThan(tester.getBottomLeft(find.text('已修正/总错题')).dy),
    );
    expect(
      tester.getCenter(find.text('4 / 20')).dx,
      lessThan(tester.getCenter(find.text('修复正确率')).dx),
    );
    expect(
      tester.getTopLeft(find.text('已修正/总错题')).dx,
      lessThan(tester.getCenter(find.byType(ErrorOverviewCard)).dx),
    );
    expect(
      tester.getTopRight(find.text('20%')).dx,
      greaterThan(tester.getCenter(find.byType(ErrorOverviewCard)).dx),
    );
    final portrait = tester.getSize(find.byType(Image));
    expect(portrait.width, 56);
    expect(portrait.height, 56);
  });

  testWidgets('a mistake card stays open while the list scrolls', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        home: Scaffold(
          body: PinnedChildHeader(
            fold: false,
            header: (_) => const ErrorOverviewCard(
              avatarId: 'sunny',
              name: '小米',
              gradeLabel: '一年级',
              fixed: 4,
              total: 20,
              rate: 20,
            ),
            child: const SizedBox(height: 1600),
          ),
        ),
      ),
    );
    expect(find.text('已修正/总错题'), findsOneWidget);
    expect(find.text('小米'), findsOneWidget);
    expect(find.text('一年级'), findsOneWidget);
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -400),
    );
    await tester.pumpAndSettle();
    expect(find.text('小米'), findsOneWidget);
    expect(find.text('一年级'), findsOneWidget);
    expect(find.byType(ChildAvatar), findsOneWidget);
    expect(find.text('已修正/总错题'), findsOneWidget);
    expect(find.text('4 / 20'), findsOneWidget);
    expect(find.text('20%'), findsOneWidget);
  });

  testWidgets('a stretched column cannot flatten a child portrait', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        home: const Scaffold(
          body: SizedBox(
            width: 320,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [ChildAvatar(id: 'sunny', size: 72)],
            ),
          ),
        ),
      ),
    );
    final portrait = tester.getSize(find.byType(Image));
    expect(portrait.width, 72);
    expect(portrait.height, 72);
  });

  testWidgets('a mistake day shows its count on the right', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        home: const Scaffold(body: ErrorDayHeader(label: '今天', count: 3)),
      ),
    );
    expect(find.text('今天'), findsOneWidget);
    expect(find.text('3 题'), findsOneWidget);
    expect(
      tester.getTopRight(find.text('3 题')).dx,
      greaterThan(tester.getTopRight(find.text('今天')).dx),
    );
  });

  testWidgets('a mistake card shows the wrong entry and its status', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        home: const Scaffold(
          body: ErrorMissCard(
            question: '3 × 2',
            wrong: '7',
            correct: '6',
            fixed: false,
          ),
        ),
      ),
    );
    expect(find.text('错题原题：'), findsNothing);
    expect(find.textContaining('错题原题'), findsNothing);
    expect(find.text('3 × 2'), findsOneWidget);
    expect(find.text('='), findsOneWidget);
    expect(find.text('（'), findsOneWidget);
    expect(find.text('7'), findsOneWidget);
    expect(find.text('）'), findsOneWidget);
    expect(find.text('3 × 2=（7）'), findsNothing);
    expect(find.byIcon(Icons.close_rounded), findsOneWidget);
    expect(find.text('待订正'), findsNothing);
    expect(find.text('正确值：'), findsOneWidget);
    expect(find.text('6'), findsOneWidget);
    expect(find.textContaining('来源'), findsNothing);
    expect(find.textContaining('计算技巧'), findsNothing);
    expect(
      tester.getTopLeft(find.text('=')).dx,
      greaterThan(tester.getTopRight(find.text('3 × 2')).dx + 4),
    );
    expect(
      tester.getTopLeft(find.text('（')).dx,
      greaterThan(tester.getTopRight(find.text('=')).dx + 4),
    );
    expect(
      tester.getTopLeft(find.text('7')).dx,
      greaterThan(tester.getTopRight(find.text('（')).dx + 4),
    );
    expect(
      tester.getTopLeft(find.text('）')).dx,
      greaterThan(tester.getTopRight(find.text('7')).dx + 4),
    );
    expect(
      tester.getTopRight(find.byIcon(Icons.close_rounded)).dx,
      greaterThan(tester.getTopRight(find.text('）')).dx),
    );
    expect(
      tester.getTopLeft(find.text('正确值：')).dy,
      greaterThan(tester.getTopLeft(find.text('3 × 2')).dy),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        home: const Scaffold(
          body: ErrorMissCard(
            question: '1/2 + 1/5',
            wrong: '1/2',
            correct: '3,10',
            fixed: false,
          ),
        ),
      ),
    );
    expect(find.text('3,10'), findsNothing);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('10'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        home: const Scaffold(
          body: ErrorMissCard(
            question: '3 × 2',
            wrong: '7',
            correct: '6',
            fixed: true,
          ),
        ),
      ),
    );
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    expect(find.byIcon(Icons.close_rounded), findsNothing);
    expect(find.text('已订正'), findsNothing);
    expect(find.text('待订正'), findsNothing);
    final mark = tester.widget<Icon>(find.byIcon(Icons.check_rounded));
    expect(mark.color, const Color(0xFF2C6B48));

    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        home: const Scaffold(
          body: ErrorMissCard(
            question: '10+？=12',
            wrong: '3',
            correct: '2',
            fixed: false,
          ),
        ),
      ),
    );
    expect(find.text('10+？'), findsOneWidget);
    expect(find.text('12'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('10+？=12'), findsNothing);
    expect(
      tester.getTopLeft(find.text('=')).dx,
      greaterThan(tester.getTopRight(find.text('10+？')).dx + 4),
    );
    expect(
      tester.getTopLeft(find.text('12')).dx,
      greaterThan(tester.getTopRight(find.text('=')).dx + 4),
    );
    expect(
      tester.getTopLeft(find.text('（')).dx,
      greaterThan(tester.getTopRight(find.text('12')).dx + 4),
    );
    expect(find.byIcon(Icons.close_rounded), findsOneWidget);
  });

  test('a practice record card is titled with the calendar date', () {
    expect(trainingDateTitle('2026-12-01', const Copy('zh')), '12月1日');
    expect(trainingDateTitle('2026-11-03', const Copy('en')), '11/3');
  });

  testWidgets('a practice answer shows the filled value and a mark', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        home: const Scaffold(
          body: PracticeAnswerRow(
            item: TrainingQuestion(
              question: '3 + 2',
              userAnswer: '5',
              rightAnswer: '5',
              isCorrect: true,
            ),
          ),
        ),
      ),
    );
    expect(find.text('练习项目'), findsNothing);
    expect(find.text('3 + 2'), findsOneWidget);
    expect(find.text('='), findsOneWidget);
    expect(find.text('（'), findsOneWidget);
    expect(find.text('5'), findsOneWidget);
    expect(find.text('）'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('=')).dx,
      greaterThan(tester.getTopRight(find.text('3 + 2')).dx + 4),
    );
    expect(
      tester.getTopLeft(find.text('（')).dx,
      greaterThan(tester.getTopRight(find.text('=')).dx + 4),
    );
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    expect(find.textContaining('你的答案'), findsNothing);
    final check = tester.widget<Icon>(find.byIcon(Icons.check_rounded));
    expect(check.size, 28);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        home: const Scaffold(
          body: PracticeAnswerRow(
            item: TrainingQuestion(
              question: '4 - 1',
              userAnswer: '9',
              rightAnswer: '3',
              isCorrect: false,
            ),
          ),
        ),
      ),
    );
    expect(find.text('4 - 1'), findsOneWidget);
    expect(find.text('9'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('=')).dx,
      greaterThan(tester.getTopRight(find.text('4 - 1')).dx + 4),
    );
    expect(find.byIcon(Icons.close_rounded), findsOneWidget);
    final cross = tester.widget<Icon>(find.byIcon(Icons.close_rounded));
    expect(cross.size, 28);
    expect(cross.color, const Color(0xFFE04848));
    expect(
      tester.getTopRight(find.byIcon(Icons.close_rounded)).dx,
      greaterThan(tester.getTopRight(find.text('）')).dx),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        home: const Scaffold(
          body: PracticeAnswerRow(
            item: TrainingQuestion(
              question: '10+？=12',
              userAnswer: '2',
              rightAnswer: '2',
              isCorrect: true,
            ),
          ),
        ),
      ),
    );
    expect(find.text('10+？'), findsOneWidget);
    expect(find.text('12'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('10+？=12'), findsNothing);
    expect(
      tester.getTopLeft(find.text('=')).dx,
      greaterThan(tester.getTopRight(find.text('10+？')).dx + 4),
    );
    expect(
      tester.getTopLeft(find.text('12')).dx,
      greaterThan(tester.getTopRight(find.text('=')).dx + 4),
    );
  });

  testWidgets('a mistake row slides open to correct or delete', (tester) async {
    var corrected = 0;
    var deleted = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        home: Scaffold(
          body: MistakeSwipeActions(
            statusLabel: '已订正',
            onCorrect: () => corrected += 1,
            onDelete: () => deleted += 1,
            child: const SizedBox(
              height: 72,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('3 × 2'),
              ),
            ),
          ),
        ),
      ),
    );
    expect(tester.getTopLeft(find.text('3 × 2')).dx, 0);
    await tester.drag(find.text('3 × 2'), const Offset(-220, 0));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('3 × 2')).dx, lessThan(-160));
    await tester.tap(find.widgetWithText(InkWell, '已订正'));
    await tester.pumpAndSettle();
    expect(corrected, 1);
    expect(deleted, 0);
    expect(tester.getTopLeft(find.text('3 × 2')).dx, 0);

    await tester.drag(find.text('3 × 2'), const Offset(-220, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(InkWell, '删除'));
    await tester.pumpAndSettle();
    expect(deleted, 1);
    expect(tester.getTopLeft(find.text('3 × 2')).dx, 0);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        home: Scaffold(
          body: MistakeSwipeActions(
            statusLabel: '未订正',
            onCorrect: () => corrected += 1,
            onDelete: () {},
            child: const SizedBox(
              height: 72,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('4 × 2'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.drag(find.text('4 × 2'), const Offset(-220, 0));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(InkWell, '未订正'), findsOneWidget);
    expect(find.widgetWithText(InkWell, '删除'), findsOneWidget);
    await tester.tap(find.widgetWithText(InkWell, '未订正'));
    await tester.pumpAndSettle();
    expect(corrected, 2);
  });

  test('a missed sum counts up and a missed difference counts back', () {
    final sum = mistakeReview('13 + 2', '15');
    expect(sum.equation, '13 + 2 = ?');
    expect(sum.steps, [
      'Step 1: Start at 13, count up 2 numbers: 14, 15.',
      'Step 2: 13 plus 2 equals 15.',
    ]);
    final difference = mistakeReview('8 − 3', '5');
    expect(difference.equation, '8 − 3 = ?');
    expect(difference.steps, [
      'Step 1: Start at 8, count back 3 numbers: 7, 6, 5.',
      'Step 2: 8 minus 3 equals 5.',
    ]);
    final missing = mistakeReview('8 + ? = 13', '5');
    expect(missing.equation, '8 + ? = 13');
    expect(
      missing.steps.first,
      contains('count up 5 numbers: 9, 10, 11, 12, 13.'),
    );
    expect(missing.steps.last, 'Step 2: 8 plus 5 equals 13.');
  });

  testWidgets('a wrong-answer review explains the count', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        home: Scaffold(
          body: ErrorItemDetailDialog(
            item: ErrorQuestion(
              id: 'm1',
              childId: 'c1',
              childName: 'Mia',
              question: '13 + 2',
              userAnswer: '14',
              rightAnswer: '15',
              practiceType: 'speed',
              practiceTime: DateTime.utc(2026, 1, 1),
              isMastered: false,
              practiceId: 'p1',
              trickId: 'k-count-on',
              stepsJson: '[]',
            ),
            onMastered: () {},
          ),
        ),
      ),
    );
    expect(find.text('错题讲解'), findsOneWidget);
    expect(find.text('13 + 2 = ?'), findsOneWidget);
    expect(find.text('你的答案'), findsOneWidget);
    expect(find.text('14'), findsOneWidget);
    expect(find.text('正确答案'), findsOneWidget);
    expect(find.text('15'), findsOneWidget);
    expect(find.text('第 1 步：从 13 开始，往上数 2 个数：14、15。'), findsOneWidget);
    expect(find.text('第 2 步：13 加 2 等于 15。'), findsOneWidget);
    expect(find.text('关闭'), findsOneWidget);
    expect(find.text('已掌握'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('错题讲解')).dy,
      lessThan(tester.getTopLeft(find.text('13 + 2 = ?')).dy),
    );
    expect(
      tester.getTopLeft(find.text('13 + 2 = ?')).dy,
      lessThan(tester.getTopLeft(find.text('你的答案')).dy),
    );
    expect(
      tester.getTopLeft(find.text('你的答案')).dy,
      lessThan(tester.getTopLeft(find.text('14')).dy),
    );
    expect(
      tester.getTopLeft(find.text('你的答案')).dy,
      lessThan(tester.getTopLeft(find.text('正确答案')).dy),
    );
    expect(
      tester.getTopLeft(find.text('正确答案')).dy,
      lessThan(
        tester.getTopLeft(find.text('第 1 步：从 13 开始，往上数 2 个数：14、15。')).dy,
      ),
    );
    expect(
      tester.getCenter(find.text('关闭')).dx,
      lessThan(tester.getCenter(find.text('已掌握')).dx),
    );
  });

  testWidgets('a finished question keeps its original stem', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        home: Scaffold(
          body: DrillBoard(
            title: '每日一练',
            onBack: () {},
            prompt: '4 + 1',
            value: '',
            showAnswer: true,
            previousPrompt: '3 + ? = 5',
            previousAnswer: '2',
            previousCorrect: true,
            nextPrompt: '6 + 1',
            status: const Text('4/20'),
            onKey: (_) {},
            onSubmit: () {},
          ),
        ),
      ),
    );
    expect(find.text('3 + 2 = 5'), findsOneWidget);
    expect(find.text('3 + ? = 5'), findsNothing);
    expect(find.textContaining('52'), findsNothing);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Icon &&
            widget.icon == Icons.check &&
            widget.color == const Color(0xFF3E9B78),
      ),
      findsOneWidget,
    );
    expect(find.text('6 + 1 = ( )'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('4/20')).dy,
      lessThan(tester.getTopLeft(find.text('3 + 2 = 5')).dy),
    );
  });

  testWidgets('question slots stay put when a neighbor is missing', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    Future<double> currentTop({String? previous, String? next}) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(Brightness.light),
          home: Scaffold(
            body: DrillBoard(
              title: '凑十法',
              onBack: () {},
              prompt: '8 + 7',
              value: '15',
              showAnswer: true,
              previousPrompt: previous,
              previousAnswer: previous == null ? null : '12',
              previousCorrect: previous == null ? null : true,
              nextPrompt: next,
              onKey: (_) {},
              onSubmit: () {},
            ),
          ),
        ),
      );
      return tester.getTopLeft(find.text('8 + 7')).dy;
    }

    final alone = await currentTop();
    final withNeighbors = await currentTop(previous: '6 + 6', next: '9 + 2');
    expect(withNeighbors, alone);
    final paren = tester.getRect(find.text(')'));
    expect(paren.width, greaterThan(4));
    expect(paren.right, lessThanOrEqualTo(390));
  });

  testWidgets('a trick step is typed under the breakdown', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        home: Scaffold(
          body: DrillBoard(
            title: '凑十法',
            onBack: () {},
            prompt: '8 + 7',
            value: '',
            showAnswer: true,
            onKey: (_) {},
            onSubmit: () {},
            detail: const Text('8 还差多少凑成 10？'),
            entry: const SizedBox(
              height: 48,
              child: AnswerReadout(value: '16'),
            ),
          ),
        ),
      ),
    );
    final equation = tester.widget<EquationLine>(find.byType(EquationLine));
    expect(equation.showAnswer, isTrue);
    expect(equation.value, isEmpty);
    expect(find.text('='), findsOneWidget);
    expect(find.text('('), findsWidgets);
    expect(find.text('8 还差多少凑成 10？'), findsOneWidget);
    final promptBox = tester.getRect(find.text('8 还差多少凑成 10？'));
    expect(promptBox.height, greaterThan(8));
    expect(promptBox.top, greaterThan(0));
    expect(promptBox.bottom, lessThan(640));
    expect(find.text('16'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('16')).dy,
      greaterThan(tester.getTopLeft(find.text('8 还差多少凑成 10？')).dy),
    );
  });

  testWidgets('a camera or album avatar is previewed as a square', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        home: Builder(
          builder: (context) {
            return TextButton(
              onPressed: () {
                confirmAvatarPreview(
                  context,
                  const AssetImage('assets/avatars/sunny.jpg'),
                  square: true,
                );
              },
              child: const Text('open'),
            );
          },
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.byType(CircleAvatar), findsNothing);
    final frame = tester.getSize(find.byType(ClipRRect));
    expect(frame.width, 144);
    expect(frame.height, 144);
  });

  testWidgets('leaving a round can save misses and starts checked', (
    tester,
  ) async {
    LeaveRoundChoice? choice;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        home: Builder(
          builder: (context) {
            return Scaffold(
              body: TextButton(
                onPressed: () async {
                  choice = await showLeaveRound(
                    context,
                    title: '离开这一轮？',
                    body: '已答的题会留到今天结束。',
                    confirm: '离开',
                    cancel: '留下',
                    saveLabel: '保存到错题集',
                  );
                },
                child: const Text('open'),
              ),
            );
          },
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('保存到错题集'), findsOneWidget);
    expect(
      tester.widget<CheckboxListTile>(find.byType(CheckboxListTile)).value,
      isTrue,
    );
    await tester.tap(find.text('离开'));
    await tester.pumpAndSettle();
    expect(choice?.leave, isTrue);
    expect(choice?.saveWrongs, isTrue);
  });

  testWidgets('done count and clock sit above the keypad', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        home: Scaffold(
          body: DrillBoard(
            title: '每日一练',
            onBack: () {},
            prompt: '4 + 1',
            value: '',
            nextPrompt: '6 + 1',
            tally: '16/20',
            clock: '01:23',
            onKey: (_) {},
            onSubmit: () {},
          ),
        ),
      ),
    );
    expect(find.text('16/20'), findsOneWidget);
    expect(find.text('01:23'), findsOneWidget);
    expect(find.text('总用时'), findsNothing);
    final count = tester.getRect(find.text('16/20'));
    final clock = tester.getRect(find.text('01:23'));
    final line = tester.getTopLeft(find.byType(Divider));
    final keypad = tester.getTopLeft(find.byType(AnswerEntry));
    expect(count.left, lessThan(clock.left));
    expect((count.top - clock.top).abs(), lessThan(2));
    expect(count.bottom, lessThanOrEqualTo(line.dy + 1));
    expect(clock.bottom, lessThanOrEqualTo(line.dy + 1));
    expect(line.dy, lessThan(keypad.dy));
    expect(clock.right, greaterThan(count.right));
    final tallyStyle = tester.widget<Text>(find.text('16/20')).style;
    final clockStyle = tester.widget<Text>(find.text('01:23')).style;
    final nextStyle = tester.widget<Text>(find.text('6 + 1 = ( )')).style;
    expect(tallyStyle?.fontSize, nextStyle?.fontSize);
    expect(clockStyle?.fontSize, nextStyle?.fontSize);
    expect(tallyStyle?.color, nextStyle?.color);
  });

  test('speed card names the grade and shows its examples', () {
    expect(speedPracticeDetail(speedDefault('K'), 'K'), '10 以内的加法和减法');
    expect(speedPracticeDetail(speedDefault('1'), '1'), '20 以内的加法和减法');
    expect(speedPracticeDetail(speedDefault('2'), '2'), '2 位数加法和减法');
    expect(speedPracticeDetail(speedDefault('3'), '3'), '100 以内的乘法口诀和除法');
    expect(speedPracticeDetail(speedDefault('4'), '4'), '2 位数乘法和除法');
    expect(
      speedPracticeDetail(speedDefault('5'), '5'),
      '10%、5%、1%，一位小数，分母是 2、5、10 的分数',
    );
    expect(
      speedPracticeDetail(speedDefault('5'), '5', language: 'en'),
      contains('10%, 5%, and 1%'),
    );

    final kindergarten = speedExamplePrompts(speedDefault('K'), 'K');
    expect(kindergarten, hasLength(3));
    for (final prompt in kindergarten) {
      final match = RegExp(r'^(\d+) ([+−]) (\d+)$').firstMatch(prompt);
      expect(match, isNotNull, reason: prompt);
      final left = int.parse(match!.group(1)!);
      final right = int.parse(match.group(3)!);
      expect(left, lessThanOrEqualTo(10));
      expect(right, lessThanOrEqualTo(10));
      if (match.group(2) == '+') {
        expect(left + right, lessThanOrEqualTo(10));
      } else {
        expect(left, greaterThanOrEqualTo(right));
      }
    }

    final facts = speedExamplePrompts(speedDefault('3'), '3');
    expect(facts, hasLength(3));
    expect(
      facts.every((prompt) => prompt.contains('×') || prompt.contains('÷')),
      isTrue,
    );

    final later = speedExamplePrompts(speedDefault('5'), '5');
    expect(later, hasLength(3));
    expect(
      later.every(
        (prompt) =>
            prompt.contains('%') ||
            prompt.contains('.') ||
            prompt.contains('/'),
      ),
      isTrue,
    );
  });

  testWidgets('a mixed speed card shows up to three examples', (tester) async {
    Future<void> pump(SpeedConfig config) {
      return tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(Brightness.light),
          home: Scaffold(
            body: SpeedHomeCard(
              key: ValueKey(config.operation),
              level: '1',
              initial: config,
              onStart: (_) async {},
            ),
          ),
        ),
      );
    }

    final mixed = speedDefault('1');
    final prompts = speedExamplePrompts(mixed, '1');
    expect(prompts.length, inInclusiveRange(1, 3));
    await pump(mixed);
    final start = tester.getTopLeft(find.text('Start'));
    final line = tester.getRect(find.text(prompts.first)).top;
    for (final prompt in prompts) {
      expect(find.text(prompt), findsOneWidget);
      final rect = tester.getRect(find.text(prompt));
      expect(rect.top, line);
      expect(rect.right, lessThanOrEqualTo(start.dx));
    }

    final addition = mixed.copyWith(operation: 'addition');
    final samples = speedExamplePrompts(addition, '1');
    await pump(addition);
    expect(find.text(samples.first), findsOneWidget);
    for (final prompt in samples.skip(1)) {
      expect(find.text(prompt), findsNothing);
    }
  });

  test('a half-finished round keeps one practice log id', () {
    final speed = SpeedView.start(
      learnerId: 'child',
      grade: '1',
      config: speedDefault('1'),
      items: const [
        Problem(trickId: 'speed', prompt: '1 + 1', finalAnswer: '2', steps: []),
      ],
      previousBest: 0,
    );
    final restored = SpeedView.fromJson(
      jsonDecode(jsonEncode(speed.toJson())) as Map<String, dynamic>,
    );
    expect(restored.logId, speed.logId);
    expect(restored.copy(answered: 1).logId, speed.logId);

    final practice = PracticeView.start(
      learnerId: 'child',
      trickId: 'make-10',
      items: const [
        Problem(
          trickId: 'make-10',
          prompt: '8 + 7',
          finalAnswer: '15',
          steps: [],
        ),
      ],
    );
    final resumed = PracticeView.fromJson(
      jsonDecode(jsonEncode(practice.toJson())) as Map<String, dynamic>,
    );
    expect(resumed.logId, practice.logId);
    expect(resumed.copy(index: 1).logId, practice.logId);
  });

  test('speed digit settings change the generated problems', () {
    int width(int value) => value == 0 ? 1 : value.abs().toString().length;

    final wide = speedDefault(
      '1',
    ).copyWith(operation: 'addition', digitMin: 3, digitMax: 3);
    expect(speedPracticeDetail(wide, '1'), '3 位数的加法');
    for (var i = 0; i < 20; i++) {
      final problem = nextSpeedProblem(wide, '1', Random(i));
      final match = RegExp(r'^(\d+) \+ (\d+)$').firstMatch(problem.prompt);
      expect(match, isNotNull, reason: problem.prompt);
      final left = int.parse(match!.group(1)!);
      final right = int.parse(match.group(2)!);
      expect(max(width(left), width(right)), 3);
      expect(min(width(left), width(right)), inInclusiveRange(2, 3));
      expect(left + right, lessThanOrEqualTo(2000));
      expect(problem.finalAnswer, '${left + right}');
    }

    final narrow = speedDefault(
      '2',
    ).copyWith(operation: 'subtraction', digitMin: 1, digitMax: 1);
    for (var i = 0; i < 20; i++) {
      final problem = nextSpeedProblem(narrow, '2', Random(i));
      final match = RegExp(r'^(\d+) − (\d+)$').firstMatch(problem.prompt);
      expect(match, isNotNull, reason: problem.prompt);
      final left = int.parse(match!.group(1)!);
      final right = int.parse(match.group(2)!);
      expect(width(left), 1);
      expect(width(right), 1);
      expect(left, greaterThanOrEqualTo(right));
    }

    final factors = speedDefault(
      '4',
    ).copyWith(operation: 'multiplication', digitMin: 2, digitMax: 3);
    for (var i = 0; i < 20; i++) {
      final problem = nextSpeedProblem(factors, '4', Random(i));
      final match = RegExp(r'^(\d+) × (\d+)$').firstMatch(problem.prompt);
      expect(match, isNotNull, reason: problem.prompt);
      final left = int.parse(match!.group(1)!);
      final right = int.parse(match.group(2)!);
      expect(max(width(left), width(right)), 3);
      expect(min(width(left), width(right)), 2);
      expect(width(left * right), lessThanOrEqualTo(5));
      expect(problem.finalAnswer, '${left * right}');
    }

    final division = speedDefault(
      '3',
    ).copyWith(operation: 'division', digitMin: 2, digitMax: 2);
    for (var i = 0; i < 20; i++) {
      final problem = nextSpeedProblem(division, '3', Random(i));
      final match = RegExp(r'^(\d+) ÷ (\d+)$').firstMatch(problem.prompt);
      expect(match, isNotNull, reason: problem.prompt);
      final dividend = int.parse(match!.group(1)!);
      final divisor = int.parse(match.group(2)!);
      expect(width(dividend), 2);
      expect(width(divisor), 2);
      expect(divisor, greaterThan(0));
      expect(dividend % divisor, 0);
      expect(width(dividend ~/ divisor), 1);
      expect(problem.finalAnswer, '${dividend ~/ divisor}');
    }
  });

  test('each grade stays inside its operations', () {
    final kindergarten = speedDefault('K');
    for (var i = 0; i < 20; i++) {
      final problem = nextSpeedProblem(kindergarten, 'K', Random(i));
      final match = RegExp(r'^(\d+) ([+−]) (\d+)$').firstMatch(problem.prompt);
      expect(match, isNotNull);
      final a = int.parse(match!.group(1)!);
      final b = int.parse(match.group(3)!);
      expect(a, lessThanOrEqualTo(10));
      expect(b, lessThanOrEqualTo(10));
      if (match.group(2) == '+') {
        expect(a + b, lessThanOrEqualTo(10));
      } else {
        expect(b, lessThanOrEqualTo(a));
      }
    }

    final third = <String>{};
    for (var i = 0; i < 20; i++) {
      third.add(pickSpeedOperation('mixed', '3', Random(i)));
    }
    expect(third, {'multiplication', 'division'});

    final fifth = speedDefault('5');
    for (var i = 0; i < 30; i++) {
      final problem = nextSpeedProblem(fifth, '5', Random(i));
      expect(problem.finalAnswer.length, lessThanOrEqualTo(8));
      expect(problem.finalAnswer.contains('-'), isFalse);
      final parts = problem.finalAnswer.split('.');
      expect(parts.length, lessThanOrEqualTo(2));
      if (parts.length == 2) expect(parts[1].length, 1);
      final op = pickSpeedOperation('mixed', '5', Random(i));
      expect(['percent', 'decimal', 'fraction'], contains(op));
    }
    expect(spokenPrompt('1/2 + 3/10'), '二分之一加十分之三');
    final fractions = speedDefault('5').copyWith(operation: 'fraction');
    for (var i = 0; i < 20; i++) {
      final problem = nextSpeedProblem(fractions, '5', Random(i));
      final match = RegExp(
        r'^(\d+)/(\d+) ([+−]) (\d+)/(\d+)$',
      ).firstMatch(problem.prompt);
      expect(match, isNotNull);
      final left = int.parse(match!.group(1)!);
      final denominator = int.parse(match.group(2)!);
      final right = int.parse(match.group(4)!);
      expect(match.group(5), '$denominator');
      final numer = match.group(3) == '+' ? left + right : left - right;
      final answer = numer % denominator == 0
          ? '${numer ~/ denominator}'
          : '$numer,$denominator';
      expect(problem.finalAnswer, answer);
      if (answer == '1') expect(sameNumber('1', problem.finalAnswer), isTrue);
      expect(fractionResult(problem.prompt), isTrue);
    }
  });

  test('training log keeps thirty days and groups newest first', () {
    final now = DateTime.utc(2026, 11, 28, 8);
    TrainingPractice row(int daysAgo, String id) {
      return TrainingPractice(
        id: id,
        learnerId: 'child',
        type: 'daily',
        questionCount: 2,
        correctCount: 1,
        durationMs: 65000,
        finishedAt: now.subtract(Duration(days: daysAgo, hours: 1)),
        questionItems: const [
          TrainingQuestion(
            question: '1+1',
            userAnswer: '2',
            rightAnswer: '2',
            isCorrect: true,
          ),
        ],
      );
    }

    expect(
      trainingIsRecent(now.subtract(const Duration(days: 29)), now),
      isTrue,
    );
    expect(
      trainingIsRecent(now.subtract(const Duration(days: 30, hours: 1)), now),
      isFalse,
    );

    final days = groupTrainingDays(
      childId: 'child',
      childName: '小米',
      childAvatar: 'a',
      practices: [row(31, 'old'), row(0, 'today'), row(1, 'yesterday')],
      now: now,
    );
    expect(days.map((day) => day.practiceDate).toList(), [
      formatYmd(now.toLocal()),
      formatYmd(now.subtract(const Duration(days: 1)).toLocal()),
    ]);
    expect(days.first.childName, '小米');
    expect(days.first.practiceList.single.id, 'today');
    expect(days.first.accuracy, 50);
  });

  test('a week report ignores a practice from twenty days ago', () {
    final today = DateTime(2026, 11, 28, 12);
    Attempt attempt(int daysAgo) {
      return Attempt(
        id: 'a$daysAgo',
        learnerId: 'child',
        trickId: 'trick',
        prompt: '1 + 1',
        userAnswer: '2',
        correctAnswer: '2',
        correct: true,
        failedStep: null,
        mode: 'final',
        createdAt: today.subtract(Duration(days: daysAgo)),
      );
    }

    final attempts = [attempt(2), attempt(20)];
    final week = buildWeeklyReport(
      today: formatYmd(today),
      attempts: attempts,
      rounds: const [],
      mastery: const [],
    );
    final month = buildWeeklyReport(
      today: formatYmd(today),
      attempts: attempts,
      rounds: const [],
      mastery: const [],
      spanDays: 30,
    );
    expect(week.problems, 1);
    expect(month.problems, 2);
    expect(
      withinRecentDays(today.subtract(const Duration(days: 30)), today),
      isTrue,
    );
    expect(
      withinRecentDays(today.subtract(const Duration(days: 31)), today),
      isFalse,
    );
  });

  test('mistake filter keeps a week or a month', () {
    final now = DateTime.utc(2026, 11, 28);
    expect(
      errorInRange(now.subtract(const Duration(days: 6)), now, ErrorRange.week),
      isTrue,
    );
    expect(
      errorInRange(now.subtract(const Duration(days: 8)), now, ErrorRange.week),
      isFalse,
    );
    expect(
      errorInRange(
        now.subtract(const Duration(days: 20)),
        now,
        ErrorRange.month,
      ),
      isTrue,
    );
    expect(
      errorInRange(
        now.subtract(const Duration(days: 40)),
        now,
        ErrorRange.month,
      ),
      isFalse,
    );
    expect(errorMatchesStatus(false, ErrorStatus.open), isTrue);
    expect(errorMatchesStatus(true, ErrorStatus.open), isFalse);
    expect(errorMatchesStatus(true, ErrorStatus.corrected), isTrue);
    expect(errorMatchesStatus(false, ErrorStatus.all), isTrue);
  });

  testWidgets('mistake filter offers status and time', (tester) async {
    ({ErrorRange range, ErrorStatus status})? picked;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                picked = await showErrorFilterDialog(
                  context: context,
                  range: ErrorRange.week,
                  status: ErrorStatus.all,
                );
              },
              child: const Text('open-filter'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open-filter'));
    await tester.pumpAndSettle();
    expect(find.byType(DropdownButton<String>), findsNothing);
    expect(find.text('错题状态'), findsOneWidget);
    expect(find.text('待订正'), findsOneWidget);
    expect(find.text('已订正'), findsOneWidget);
    expect(find.text('时间'), findsOneWidget);
    expect(find.text('最近7天'), findsOneWidget);
    expect(find.text('最近30天'), findsOneWidget);
    expect(find.text('全部'), findsOneWidget);
    await tester.tap(find.text('待订正'));
    await tester.pump();
    await tester.tap(find.text('最近30天'));
    await tester.pump();
    await tester.tap(find.text('确定'));
    await tester.pumpAndSettle();
    expect(picked?.status, ErrorStatus.open);
    expect(picked?.range, ErrorRange.month);
  });

  test('mistake pdf lists the filtered problems without dates', () async {
    ErrorQuestion question({
      required String id,
      required String prompt,
      required String wrong,
      required String right,
      required DateTime time,
      bool fixed = false,
    }) {
      return ErrorQuestion(
        id: id,
        childId: 'child',
        childName: '小米',
        question: prompt,
        userAnswer: wrong,
        rightAnswer: right,
        practiceType: 'speed',
        practiceTime: time,
        isMastered: fixed,
        practiceId: 'practice',
        trickId: '',
        stepsJson: '',
      );
    }

    final older = question(
      id: 'older',
      prompt: '3 × 2',
      wrong: '7',
      right: '6',
      time: DateTime.utc(2026, 11, 1, 8),
    );
    final newer = question(
      id: 'newer',
      prompt: '8 − 3',
      wrong: '4',
      right: '5',
      time: DateTime.utc(2026, 11, 20, 8),
      fixed: true,
    );
    final blank = question(
      id: 'blank',
      prompt: '9 + 1',
      wrong: '',
      right: '10',
      time: DateTime.utc(2026, 11, 20, 9),
    );
    final rows = mistakePdfRows([older, blank, newer]);
    expect(rows.map((row) => row.problem).toList(), [
      '9 + 1 =',
      '8 − 3 =',
      '3 × 2 =',
    ]);
    final sheet = rows.map((row) => row.problem).join('\n');
    expect(sheet.contains('2026-11-01'), isFalse);
    expect(sheet.contains('2026-11-20'), isFalse);
    expect(sheet.contains('11-01'), isFalse);
    expect(sheet.contains('= 4'), isFalse);
    expect(sheet.contains('= 7'), isFalse);

    final regular = File(
      'assets/fonts/SourceSans3-Regular.ttf',
    ).readAsBytesSync();
    final bold = File(
      'assets/fonts/SourceSans3-Semibold.ttf',
    ).readAsBytesSync();
    final cjk = File('assets/fonts/NotoSansSC-Regular.ttf').readAsBytesSync();
    final bytes = await buildMistakePdf(
      questions: [older, blank, newer],
      locale: const WorksheetLocale(languageCode: 'zh', countryCode: 'CN'),
      issuedOn: DateTime(2026, 12, 1),
      regular: ByteData.sublistView(regular),
      bold: ByteData.sublistView(bold),
      cjk: ByteData.sublistView(cjk),
    );
    expect(bytes.length, greaterThan(500));
    final saved = latin1.decode(bytes, allowInvalid: true);
    expect(saved.contains('2026-11-01'), isFalse);
    expect(saved.contains('2026-11-20'), isFalse);
    expect(saved.contains('未订正'), isFalse);
    expect(saved.contains('正确值'), isFalse);
    expect(_pdfHas(bytes, '小米'), isFalse);
    expect(_pdfHas(bytes, '错题集'), isTrue);
  });

  test('practice pdf lists every problem in the round', () async {
    final lines = practicePdfLines(['3 + 4', '8 − 3', '2 + ? = 5']);
    expect(lines, ['3 + 4 =', '8 − 3 =', '2 + ? = 5']);
    final sheet = lines.join('\n');
    expect(sheet.contains('2026'), isFalse);

    final regular = File(
      'assets/fonts/SourceSans3-Regular.ttf',
    ).readAsBytesSync();
    final bold = File(
      'assets/fonts/SourceSans3-Semibold.ttf',
    ).readAsBytesSync();
    final cjk = File('assets/fonts/NotoSansSC-Regular.ttf').readAsBytesSync();
    final bytes = await buildPracticePdf(
      title: '每日一练',
      prompts: ['3 + 4', '8 − 3', '2 + ? = 5'],
      locale: const WorksheetLocale(languageCode: 'zh', countryCode: 'CN'),
      issuedOn: DateTime(2026, 12, 1),
      regular: ByteData.sublistView(regular),
      bold: ByteData.sublistView(bold),
      cjk: ByteData.sublistView(cjk),
    );
    expect(bytes.length, greaterThan(500));
    expect(_pdfHas(bytes, '小米'), isFalse);
    expect(_pdfHas(bytes, '每日一练'), isTrue);
    expect(_pdfPageCount(bytes), 1);
  });

  test('a sheet uses two columns through 40 problems and three after that', () {
    expect(sheetColumns(0), 2);
    expect(sheetColumns(1), 2);
    expect(sheetColumns(40), 2);
    expect(sheetColumns(41), 3);
    expect(sheetColumns(60), 3);
    expect(sheetColumns(120), 3);
    expect(
      sheetRowGap(bodyHeight: 590, rowHeight: 20),
      closeTo((590 - sheetRowSlack - 20 * 20) / 19, 0.01),
    );
    expect(
      packSheetRows(
        rowHeights: List.filled(25, 10),
        rowGap: 0,
        firstPageBody: 1000,
        nextPageBody: 1000,
        maxRows: sheetRowsPerPage,
      ),
      [
        [for (var i = 0; i < 20; i++) i],
        [20, 21, 22, 23, 24],
      ],
    );
  });

  test('a speed sheet stays on one page until a whole row no longer fits', () {
    final packed = packSheetRows(
      rowHeights: List.filled(7, 20),
      rowGap: 12,
      firstPageBody: 200,
      nextPageBody: 240,
    );
    expect(packed, [
      [0, 1, 2, 3, 4, 5],
      [6],
    ]);
    expect(
      packSheetRows(
        rowHeights: List.filled(4, 20),
        rowGap: 12,
        firstPageBody: 200,
        nextPageBody: 200,
      ),
      [
        [0, 1, 2, 3],
      ],
    );

    final prompts = [for (var i = 0; i < 20; i++) '${i + 1} + 1'];
    Future<List<int>> sheet(WorksheetLocale locale) {
      return buildPracticePdf(
        title: locale.zh ? '速算训练' : 'Speed Practice',
        prompts: prompts,
        locale: locale,
        issuedOn: DateTime(2026, 12, 1),
        regular: ByteData.sublistView(_pdfRegular),
        bold: ByteData.sublistView(_pdfBold),
        cjk: ByteData.sublistView(_pdfCjk),
      );
    }

    return sheet(const WorksheetLocale(languageCode: 'zh', countryCode: 'CN'))
        .then((bytes) {
          expect(_pdfPageCount(bytes), 1);
          expect(_pdfHas(bytes, '速算训练'), isTrue);
          return sheet(
            const WorksheetLocale(languageCode: 'en', countryCode: 'US'),
          );
        })
        .then((bytes) {
          expect(_pdfPageCount(bytes), 1);
          expect(_pdfHas(bytes, 'Speed Practice'), isTrue);
        });
  });

  test('forty problems fill one page and sixty stay on one page', () async {
    Future<int> pages(int count) async {
      final bytes = await buildPracticePdf(
        title: '速算训练',
        prompts: [for (var i = 0; i < count; i++) '${i + 1} + 1'],
        locale: const WorksheetLocale(languageCode: 'zh', countryCode: 'CN'),
        issuedOn: DateTime(2026, 12, 1),
        regular: ByteData.sublistView(_pdfRegular),
        bold: ByteData.sublistView(_pdfBold),
        cjk: ByteData.sublistView(_pdfCjk),
      );
      return _pdfPageCount(bytes);
    }

    expect(await pages(40), 1);
    expect(await pages(60), 1);
    expect(await pages(61), 2);
    expect(await pages(120), 2);
  });

  test('Gemini grade JSON keeps unknown answers out of true and false', () {
    const raw = '''
```json
{"items":[
  {"originalQuestion":"8+7","studentAnswer":"15","correctAnswer":"15","isCorrect":true,"note":""},
  {"originalQuestion":"6x4","studentAnswer":"22","correctAnswer":"24","isCorrect":false,"note":""},
  {"originalQuestion":"9+8","studentAnswer":"","correctAnswer":"17","isCorrect":"unknown","note":"crossed out"}
]}
```
''';
    final lines = parseGeminiGrade(raw);
    expect(lines, hasLength(3));
    expect(lines[0].isCorrect, isTrue);
    expect(lines[1].correctAnswer, '24');
    expect(lines[2].isCorrect, isNull);
    expect(lines[0].box, isNull);
  });

  test('Gemini grade JSON keeps each problem box on the photo', () {
    const raw = '''
{"items":[
  {"originalQuestion":"8+7","studentAnswer":"15","correctAnswer":"15","isCorrect":true,"note":"","box":{"left":0.1,"top":0.2,"right":0.4,"bottom":0.3}},
  {"originalQuestion":"6x4","studentAnswer":"22","correctAnswer":"24","isCorrect":false,"note":"","box":{"left":100,"top":400,"right":360,"bottom":520}}
]}
''';
    final lines = parseGeminiGrade(raw);
    expect(lines[0].box?.left, 0.1);
    expect(lines[0].box?.bottom, 0.3);
    expect(lines[1].box?.left, 0.1);
    expect(lines[1].box?.top, 0.4);
  });

  test('Gemini grade JSON reads a box_2d when box is missing', () {
    const raw = '''
{"items":[
  {"originalQuestion":"7x8","studentAnswer":"48","correctAnswer":"56","isCorrect":false,"note":"","box_2d":[120,80,280,520]}
]}
''';
    final lines = parseGeminiGrade(raw);
    expect(lines.single.box?.top, 0.12);
    expect(lines.single.box?.left, 0.08);
    expect(lines.single.box?.bottom, 0.28);
    expect(lines.single.box?.right, 0.52);
  });

  test(
    'Gemini grade JSON keeps a box that mixes fractions and 0-1000 edges',
    () {
      const raw = '''
{"items":[
  {"originalQuestion":"7x8","studentAnswer":"48","correctAnswer":"56","isCorrect":"false","note":"","box":{"left":0.638,"top":46,"right":0.902,"bottom":481}}
]}
''';
      final lines = parseGeminiGrade(raw);
      expect(lines.single.box?.left, 0.638);
      expect(lines.single.box?.top, 0.046);
      expect(lines.single.box?.right, 0.902);
      expect(lines.single.box?.bottom, 0.481);
    },
  );

  test('Gemini grade JSON keeps the handwritten answer box', () {
    const raw = '''
{"items":[
  {"originalQuestion":"7x8","studentAnswer":"48","correctAnswer":"56","isCorrect":"false","note":"","box":{"left":0.08,"top":0.10,"right":0.44,"bottom":0.22},"answerBox":{"left":0.30,"top":0.10,"right":0.44,"bottom":0.22}}
]}
''';
    final lines = parseGeminiGrade(raw);
    expect(lines.single.answerBox?.left, 0.30);
    expect(lines.single.answerBox?.right, 0.44);
  });

  test('photo grade caption keeps the printed operators', () {
    expect(
      photoGradeCaption(
        const GradedLine(
          originalQuestion: '7x8',
          studentAnswer: '48',
          correctAnswer: '56',
          isCorrect: false,
          note: '',
        ),
      ),
      '7x8 = 48',
    );
    expect(
      photoGradeCaption(
        const GradedLine(
          originalQuestion: '14÷2=',
          studentAnswer: '7',
          correctAnswer: '7',
          isCorrect: true,
          note: '',
        ),
      ),
      '14÷2 = 7',
    );
    expect(
      photoGradeCaption(
        const GradedLine(
          originalQuestion: '3×1/2',
          studentAnswer: '3/2',
          correctAnswer: '3/2',
          isCorrect: true,
          note: '',
        ),
      ),
      '3×1/2 = 3/2',
    );
    expect(
      photoGradeCaption(
        const GradedLine(
          originalQuestion: '3*1/2',
          studentAnswer: '3/2',
          correctAnswer: '3/2',
          isCorrect: true,
          note: '',
        ),
      ),
      '3×1/2 = 3/2',
    );
    expect(restorePhotoMathText(r'3\times\frac{1}{2}'), '3×1/2');
    expect(restorePhotoMathText(r'\frac{1}{2}'), '1/2');
    expect(restorePhotoMathText('7x8'), '7x8');
    expect(restorePhotoMathText('14÷2'), '14÷2');
  });

  test('a graded page draws a mark beside the problem box', () {
    final page = img.Image(width: 200, height: 120);
    img.fill(page, color: img.ColorRgb8(255, 255, 255));
    final jpeg = Uint8List.fromList(img.encodeJpg(page, quality: 90));
    final marked = markGradedPage(
      MarkedPage(jpeg, const [
        GradedLine(
          originalQuestion: '8+7',
          studentAnswer: '15',
          correctAnswer: '15',
          isCorrect: true,
          note: '',
          box: GradeBox(left: 0.1, top: 0.2, right: 0.4, bottom: 0.45),
        ),
      ]),
    );
    final decoded = img.decodeImage(marked);
    expect(decoded, isNotNull);
    var ink = 0;
    for (final pixel in decoded!) {
      if (pixel.r < 250 || pixel.g < 250 || pixel.b < 250) ink++;
    }
    expect(ink, greaterThan(20));
    expect(marked, isNot(jpeg));
    var rightInk = 0;
    for (var y = 0; y < decoded.height; y++) {
      for (var x = (decoded.width * 0.45).round(); x < decoded.width; x++) {
        final pixel = decoded.getPixel(x, y);
        if (pixel.r < 250 || pixel.g < 250 || pixel.b < 250) rightInk++;
      }
    }
    expect(rightInk, greaterThan(20));
  });

  test('a right-column mark stays on the right edge of the photo', () {
    final page = img.Image(width: 200, height: 120);
    img.fill(page, color: img.ColorRgb8(255, 255, 255));
    final jpeg = Uint8List.fromList(img.encodeJpg(page, quality: 90));
    final marked = markGradedPage(
      MarkedPage(jpeg, const [
        GradedLine(
          originalQuestion: '6x15',
          studentAnswer: '60',
          correctAnswer: '90',
          isCorrect: false,
          note: '',
          box: GradeBox(left: 0.57, top: 0.43, right: 0.95, bottom: 0.57),
          answerBox: GradeBox(left: 0.82, top: 0.43, right: 0.95, bottom: 0.57),
        ),
      ]),
    );
    final decoded = img.decodeImage(marked)!;
    var leftInk = 0;
    var rightInk = 0;
    for (var y = 0; y < decoded.height; y++) {
      for (var x = 0; x < decoded.width; x++) {
        final pixel = decoded.getPixel(x, y);
        if (pixel.r >= 250 && pixel.g >= 250 && pixel.b >= 250) continue;
        if (x < decoded.width * 0.5) {
          leftInk++;
        } else {
          rightInk++;
        }
      }
    }
    expect(rightInk, greaterThan(leftInk));
    expect(rightInk, greaterThan(20));
  });

  test('a two-column mark sits beside the handwritten answer', () {
    final page = img.Image(width: 400, height: 200);
    img.fill(page, color: img.ColorRgb8(255, 255, 255));
    img.fillRect(
      page,
      x1: 78,
      y1: 42,
      x2: 108,
      y2: 68,
      color: img.ColorRgb8(20, 20, 20),
    );
    img.fillRect(
      page,
      x1: 278,
      y1: 42,
      x2: 308,
      y2: 68,
      color: img.ColorRgb8(20, 20, 20),
    );
    final jpeg = Uint8List.fromList(img.encodeJpg(page, quality: 90));
    final marked = markGradedPage(
      MarkedPage(jpeg, const [
        GradedLine(
          originalQuestion: '7x8',
          studentAnswer: '48',
          correctAnswer: '56',
          isCorrect: false,
          note: '',
          box: GradeBox(left: 0.05, top: 0.16, right: 0.48, bottom: 0.40),
          answerBox: GradeBox(left: 0.18, top: 0.16, right: 0.48, bottom: 0.40),
        ),
        GradedLine(
          originalQuestion: '2x8',
          studentAnswer: '16',
          correctAnswer: '16',
          isCorrect: true,
          note: '',
          box: GradeBox(left: 0.52, top: 0.16, right: 0.96, bottom: 0.40),
          answerBox: GradeBox(left: 0.70, top: 0.16, right: 0.96, bottom: 0.40),
        ),
      ]),
    );
    final decoded = img.decodeImage(marked)!;
    int markX({required bool red}) {
      var sum = 0;
      var count = 0;
      for (var y = 0; y < decoded.height; y++) {
        for (var x = 0; x < decoded.width; x++) {
          final pixel = decoded.getPixel(x, y);
          final hit = red
              ? pixel.r > 150 && pixel.g < 90 && pixel.b < 90
              : pixel.g > 110 && pixel.r < 80 && pixel.b < 110;
          if (!hit) continue;
          sum += x;
          count++;
        }
      }
      expect(count, greaterThan(8));
      return (sum / count).round();
    }

    expect(markX(red: true), lessThan(160));
    expect(markX(red: true), greaterThan(108));
    expect(markX(red: false), lessThan(360));
    expect(markX(red: false), greaterThan(308));
  });

  test('a graded page still draws marks when boxes are missing', () {
    final page = img.Image(width: 200, height: 120);
    img.fill(page, color: img.ColorRgb8(255, 255, 255));
    final jpeg = Uint8List.fromList(img.encodeJpg(page, quality: 90));
    final marked = markGradedPage(
      MarkedPage(jpeg, const [
        GradedLine(
          originalQuestion: '7x8',
          studentAnswer: '48',
          correctAnswer: '56',
          isCorrect: false,
          note: '',
        ),
      ]),
    );
    final decoded = img.decodeImage(marked);
    expect(decoded, isNotNull);
    var ink = 0;
    for (final pixel in decoded!) {
      if (pixel.r < 250 || pixel.g < 250 || pixel.b < 250) ink++;
    }
    expect(ink, greaterThan(20));
  });

  test('a learning report compares this week with last week', () {
    TrainingPractice practice({
      required String id,
      required DateTime at,
      required List<TrainingQuestion> items,
      int durationMs = 20000,
    }) {
      return TrainingPractice(
        id: id,
        learnerId: 'child',
        type: 'speed',
        questionCount: items.length,
        correctCount: items.where((item) => item.isCorrect).length,
        durationMs: durationMs,
        finishedAt: at,
        questionItems: items,
      );
    }

    TrainingQuestion question(String prompt, bool correct, String answer) {
      return TrainingQuestion(
        question: prompt,
        userAnswer: correct ? answer : '0',
        rightAnswer: answer,
        isCorrect: correct,
      );
    }

    final thisWeek = DateTime(2026, 11, 24, 16);
    final lastWeek = DateTime(2026, 11, 17, 16);
    final report = buildLearningReport(
      today: '2026-11-25',
      month: false,
      practices: [
        practice(
          id: 'now',
          at: thisWeek,
          items: [
            question('4 + 3', true, '7'),
            question('6 + 2', true, '8'),
            question('5 + 4', true, '9'),
            question('3 + 3', true, '6'),
            question('2 + 2', true, '4'),
            question('1 + 1', true, '2'),
            question('27 + 16', false, '43'),
            question('27 + 16', false, '43'),
            question('34 + 18', false, '52'),
            question('46 + 27', false, '73'),
          ],
        ),
        practice(
          id: 'then',
          at: lastWeek,
          items: [
            for (var i = 0; i < 5; i++) question('1 + 1', true, '2'),
            for (var i = 0; i < 5; i++) question('2 + 2', false, '4'),
          ],
        ),
      ],
      streak: 7,
    );

    expect(report.window.start, '2026-11-19');
    expect(report.window.days, hasLength(7));
    expect(report.sessions, 1);
    expect(report.problems, 10);
    expect(report.accuracy, 60);
    expect(report.previousProblems, 10);
    expect(report.accuracyChange, 10);
    expect(report.tone, ReportTone.accuracyUp);
    expect(report.wrongCount, 4);
    expect(report.topWrongs.first.key, 'carrying');
    expect(report.repeats.single.prompt, '27 + 16');
    expect(report.operations.first.key, 'addition');
    expect(report.facts.map((stat) => stat.key), contains('sums-100'));
    expect(report.focusKey, 'sums-100');
    expect(report.badges, isEmpty);
    expect(report.milestones.map((mark) => mark.kind), contains('streak'));
    expect(configForFocus('1', 'carrying').operation, 'addition');
    expect(skillLevel(9, 10), SkillLevel.mastered);
    expect(skillLevel(7, 10), SkillLevel.developing);
    expect(skillLevel(3, 10), SkillLevel.needsPractice);
    expect(classifyPrompt('1/2 + 3/10')?.operation, 'fraction');
    expect(classifyPrompt('10% of 80')?.operation, 'percent');

    final quiet = buildLearningReport(
      today: '2026-11-25',
      month: false,
      practices: [
        practice(
          id: 'old',
          at: lastWeek,
          items: [question('4 + 3', true, '7')],
        ),
      ],
    );
    expect(quiet.quiet, isTrue);
    expect(quiet.lastAccuracy, 100);
    expect(reportWindow(today: '2026-11-25', month: true).days, hasLength(30));
  });
}

final _pdfRegular = File(
  'assets/fonts/SourceSans3-Regular.ttf',
).readAsBytesSync();
final _pdfBold = File(
  'assets/fonts/SourceSans3-Semibold.ttf',
).readAsBytesSync();
final _pdfCjk = File('assets/fonts/NotoSansSC-Regular.ttf').readAsBytesSync();

int _pdfPageCount(List<int> bytes) {
  final text = latin1.decode(bytes, allowInvalid: true);
  return RegExp(r'/Type\s*/Page(?!s)').allMatches(text).length;
}

bool _pdfHas(List<int> bytes, String text) {
  if (latin1.decode(bytes, allowInvalid: true).contains(text)) return true;
  final units = text.codeUnits;
  final encoded = <int>[];
  for (final unit in units) {
    encoded
      ..add((unit >> 8) & 0xff)
      ..add(unit & 0xff);
  }
  for (var i = 0; i + encoded.length <= bytes.length; i++) {
    var same = true;
    for (var j = 0; j < encoded.length; j++) {
      if (bytes[i + j] != encoded[j]) {
        same = false;
        break;
      }
    }
    if (same) return true;
  }
  return false;
}
