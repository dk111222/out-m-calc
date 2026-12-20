import 'dart:developer' as developer;
import 'dart:math';

import 'core.dart';
import 'digit_drill.dart';

class StepAsk {
  const StepAsk(this.number, this.ask, this.answer);

  final int number;
  final String ask;
  final String answer;

  Map<String, Object> toJson() => {'n': number, 'ask': ask, 'answer': answer};

  factory StepAsk.fromJson(Map<String, dynamic> json) => StepAsk(
    json['n'] as int,
    json['ask'] as String,
    json['answer'] as String,
  );
}

class Problem {
  const Problem({
    required this.trickId,
    required this.prompt,
    required this.finalAnswer,
    required this.steps,
    this.guided = false,
    this.review = false,
    this.reviewSlot,
    this.repairWrongId,
  });

  final String trickId;
  final String prompt;
  final String finalAnswer;
  final List<StepAsk> steps;
  final bool guided;
  final bool review;
  final int? reviewSlot;
  final String? repairWrongId;

  String get signature => '$trickId|$prompt';

  Problem copyWith({
    String? trickId,
    bool? guided,
    bool? review,
    int? reviewSlot,
    String? repairWrongId,
    bool clearRepair = false,
  }) {
    return Problem(
      trickId: trickId ?? this.trickId,
      prompt: prompt,
      finalAnswer: finalAnswer,
      steps: steps,
      guided: guided ?? this.guided,
      review: review ?? this.review,
      reviewSlot: reviewSlot ?? this.reviewSlot,
      repairWrongId: clearRepair ? null : (repairWrongId ?? this.repairWrongId),
    );
  }

  Map<String, Object?> toJson() => {
    'trickId': trickId,
    'prompt': prompt,
    'finalAnswer': finalAnswer,
    'guided': guided,
    'review': review,
    'reviewSlot': reviewSlot,
    'repairWrongId': repairWrongId,
    'steps': steps.map((step) => step.toJson()).toList(),
  };

  factory Problem.fromJson(Map<String, dynamic> json) {
    return Problem(
      trickId: json['trickId'] as String,
      prompt: json['prompt'] as String,
      finalAnswer: json['finalAnswer'] as String,
      guided: json['guided'] as bool? ?? false,
      review: json['review'] as bool? ?? false,
      reviewSlot: json['reviewSlot'] as int?,
      repairWrongId: json['repairWrongId'] as String?,
      steps: (json['steps'] as List)
          .map((item) => StepAsk.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }
}

Problem oneMore(int n) {
  final next = n + 1;
  return Problem(
    trickId: 'k-one-more',
    prompt: '$n + 1',
    finalAnswer: '$next',
    steps: [
      StepAsk(1, 'What number do you start at?', '$n'),
      StepAsk(2, 'What is one more than $n?', '$next'),
    ],
  );
}

Problem oneLess(int n) {
  final prev = n - 1;
  return Problem(
    trickId: 'k-one-less',
    prompt: '$n − 1',
    finalAnswer: '$prev',
    steps: [
      StepAsk(1, 'What number do you start at?', '$n'),
      StepAsk(2, 'What is one less than $n?', '$prev'),
    ],
  );
}

Problem countOn(int start, int hops) {
  final next = start + 1;
  final sum = start + hops;
  return Problem(
    trickId: 'k-count-on',
    prompt: '$start + $hops',
    finalAnswer: '$sum',
    steps: [
      StepAsk(1, 'Start at $start. What number comes next?', '$next'),
      StepAsk(2, 'Count on $hops. What is $start + $hops?', '$sum'),
    ],
  );
}

Problem countBack(int start, int hops) {
  final before = start - 1;
  final left = start - hops;
  return Problem(
    trickId: 'k-count-back',
    prompt: '$start − $hops',
    finalAnswer: '$left',
    steps: [
      StepAsk(
        1,
        'Start at $start. What number comes just before it?',
        '$before',
      ),
      StepAsk(2, 'Count back $hops. What is $start − $hops?', '$left'),
    ],
  );
}

Problem pairsToFive(int n) {
  final gap = 5 - n;
  return Problem(
    trickId: 'k-pairs-5',
    prompt: '$n + ? = 5',
    finalAnswer: '$gap',
    steps: [
      StepAsk(1, 'How many more does $n need to make 5?', '$gap'),
      StepAsk(2, 'What is $n + $gap?', '5'),
    ],
  );
}

Problem pairsToTen(int n) {
  final gap = 10 - n;
  return Problem(
    trickId: 'k-pairs-10',
    prompt: '$n + ? = 10',
    finalAnswer: '$gap',
    steps: [
      StepAsk(1, 'How many more does $n need to make 10?', '$gap'),
      StepAsk(2, 'What is $n + $gap?', '10'),
    ],
  );
}

Problem doublesTo(int n) {
  final sum = n + n;
  return Problem(
    trickId: 'k-doubles',
    prompt: '$n + $n',
    finalAnswer: '$sum',
    steps: [
      StepAsk(1, 'What is the same number again?', '$n'),
      StepAsk(2, 'What is $n + $n?', '$sum'),
    ],
  );
}

Problem partsOfWhole(int whole, int part) {
  final other = whole - part;
  return Problem(
    trickId: 'k-part-whole',
    prompt: '$part + ? = $whole',
    finalAnswer: '$other',
    steps: [
      StepAsk(1, 'The whole is $whole. What is the whole?', '$whole'),
      StepAsk(2, 'One part is $part. What is the other part?', '$other'),
    ],
  );
}

Problem gradeOneDoubles(int n) {
  final sum = n + n;
  return Problem(
    trickId: 'g1-doubles',
    prompt: '$n + $n',
    finalAnswer: '$sum',
    steps: [
      StepAsk(1, 'What is the same number again?', '$n'),
      StepAsk(2, 'What is $n + $n?', '$sum'),
    ],
  );
}

Problem nearDoubles(int smaller) {
  final bigger = smaller + 1;
  final doubled = smaller + smaller;
  final sum = doubled + 1;
  return Problem(
    trickId: 'g1-near-doubles',
    prompt: '$smaller + $bigger',
    finalAnswer: '$sum',
    steps: [
      StepAsk(1, 'What is $smaller + $smaller?', '$doubled'),
      StepAsk(2, 'One more than that. What is $smaller + $bigger?', '$sum'),
    ],
  );
}

Problem pairsToTwenty(int n) {
  final gap = 20 - n;
  return Problem(
    trickId: 'g1-pairs-20',
    prompt: '$n + ? = 20',
    finalAnswer: '$gap',
    steps: [
      StepAsk(1, 'How many more does $n need to make 20?', '$gap'),
      StepAsk(2, 'What is $n + $gap?', '20'),
    ],
  );
}

Problem thinkAddition(int total, int part) {
  final other = total - part;
  return Problem(
    trickId: 'g1-think-add',
    prompt: '$total − $part',
    finalAnswer: '$other',
    steps: [
      StepAsk(1, 'What do you add to $part to make $total?', '$other'),
      StepAsk(2, 'So what is $total − $part?', '$other'),
    ],
  );
}

Problem tenMore(int n) {
  final tens = n ~/ 10;
  final next = n + 10;
  return Problem(
    trickId: 'g1-ten-more',
    prompt: '$n + 10',
    finalAnswer: '$next',
    steps: [
      StepAsk(1, 'How many tens are in $n?', '$tens'),
      StepAsk(2, 'One more ten. What is $n + 10?', '$next'),
    ],
  );
}

Problem tenLess(int n) {
  final tens = n ~/ 10;
  final next = n - 10;
  return Problem(
    trickId: 'g1-ten-less',
    prompt: '$n − 10',
    finalAnswer: '$next',
    steps: [
      StepAsk(1, 'How many tens are in $n?', '$tens'),
      StepAsk(2, 'One less ten. What is $n − 10?', '$next'),
    ],
  );
}

Problem addTens(int tensA, int tensB) {
  final tens = tensA + tensB;
  final sum = tens * 10;
  return Problem(
    trickId: 'g1-add-tens',
    prompt: '${tensA * 10} + ${tensB * 10}',
    finalAnswer: '$sum',
    steps: [
      StepAsk(1, 'What is $tensA + $tensB?', '$tens'),
      StepAsk(2, 'What is ${tensA * 10} + ${tensB * 10}?', '$sum'),
    ],
  );
}

Problem subTens(int tensA, int tensB) {
  final tens = tensA - tensB;
  final left = tens * 10;
  return Problem(
    trickId: 'g1-sub-tens',
    prompt: '${tensA * 10} − ${tensB * 10}',
    finalAnswer: '$left',
    steps: [
      StepAsk(1, 'What is $tensA − $tensB?', '$tens'),
      StepAsk(2, 'What is ${tensA * 10} − ${tensB * 10}?', '$left'),
    ],
  );
}

Problem makeTen(int a, int b, {String id = 'g1-make-10'}) {
  final need = 10 - a;
  final left = b - need;
  final sum = 10 + left;
  return Problem(
    trickId: id,
    prompt: '$a + $b',
    finalAnswer: '$sum',
    steps: [
      StepAsk(1, 'How many does $a need to make 10?', '$need'),
      StepAsk(2, 'After you take that from $b, what is left?', '$left'),
      StepAsk(3, 'What is 10 plus the leftover?', '$sum'),
    ],
  );
}

Problem bridgeNextTen(int n, int ones) {
  final digit = n % 10;
  final need = 10 - digit;
  final left = ones - need;
  final sum = n + ones;
  return Problem(
    trickId: 'g2-bridge-ten',
    prompt: '$n + $ones',
    finalAnswer: '$sum',
    steps: [
      StepAsk(1, 'How many does $n need to make the next ten?', '$need'),
      StepAsk(2, 'After you take that from $ones, what is left?', '$left'),
      StepAsk(3, 'What is ${n + need} + $left?', '$sum'),
    ],
  );
}

Problem plusTens(int n, int tens) {
  final have = n ~/ 10;
  final ones = n % 10;
  final sumTens = have + tens;
  final sum = n + tens * 10;
  return Problem(
    trickId: 'g2-plus-tens',
    prompt: '$n + ${tens * 10}',
    finalAnswer: '$sum',
    steps: [
      StepAsk(1, 'What is $have + $tens?', '$sumTens'),
      StepAsk(2, 'The ones stay $ones. What is $n + ${tens * 10}?', '$sum'),
    ],
  );
}

Problem minusTens(int n, int tens) {
  final have = n ~/ 10;
  final ones = n % 10;
  final leftTens = have - tens;
  final left = n - tens * 10;
  return Problem(
    trickId: 'g2-minus-tens',
    prompt: '$n − ${tens * 10}',
    finalAnswer: '$left',
    steps: [
      StepAsk(1, 'What is $have − $tens?', '$leftTens'),
      StepAsk(2, 'The ones stay $ones. What is $n − ${tens * 10}?', '$left'),
    ],
  );
}

Problem bridgeBackTen(int n, int ones) {
  final digit = n % 10;
  final rest = ones - digit;
  final landed = n - digit;
  final result = landed - rest;
  return Problem(
    trickId: 'g2-bridge-back',
    prompt: '$n − $ones',
    finalAnswer: '$result',
    steps: [
      StepAsk(1, 'What is $n − $digit?', '$landed'),
      StepAsk(2, 'How many of $ones are still left to take?', '$rest'),
      StepAsk(3, 'What is $landed − $rest?', '$result'),
    ],
  );
}

Problem pairsToHundred(int tens) {
  final gap = 10 - tens;
  final partner = gap * 10;
  return Problem(
    trickId: 'g2-pairs-100',
    prompt: '${tens * 10} + ? = 100',
    finalAnswer: '$partner',
    steps: [
      StepAsk(1, 'How many more tens does $tens need to make 10?', '$gap'),
      StepAsk(2, 'What is ${tens * 10} + $partner?', '100'),
    ],
  );
}

Problem threeWithTen(int pair, int extra) {
  final other = 10 - pair;
  final sum = 10 + extra;
  return Problem(
    trickId: 'g2-three-add',
    prompt: '$extra + $pair + $other',
    finalAnswer: '$sum',
    steps: [
      StepAsk(1, 'What is $pair + $other?', '10'),
      StepAsk(2, 'What is 10 + $extra?', '$sum'),
    ],
  );
}

Problem hundredMore(int n) {
  final hundreds = n ~/ 100;
  final next = n + 100;
  return Problem(
    trickId: 'g2-hundred-more',
    prompt: '$n + 100',
    finalAnswer: '$next',
    steps: [
      StepAsk(1, 'How many hundreds are in $n?', '$hundreds'),
      StepAsk(2, 'One more hundred. What is $n + 100?', '$next'),
    ],
  );
}

Problem hundredLess(int n) {
  final hundreds = n ~/ 100;
  final next = n - 100;
  return Problem(
    trickId: 'g2-hundred-less',
    prompt: '$n − 100',
    finalAnswer: '$next',
    steps: [
      StepAsk(1, 'How many hundreds are in $n?', '$hundreds'),
      StepAsk(2, 'One less hundred. What is $n − 100?', '$next'),
    ],
  );
}

Problem timesTwo(int n) {
  final sum = n + n;
  return Problem(
    trickId: 'g2-times-2',
    prompt: '$n × 2',
    finalAnswer: '$sum',
    steps: [
      StepAsk(1, 'What is $n + $n?', '$sum'),
      StepAsk(2, 'What is $n × 2?', '$sum'),
    ],
  );
}

Problem timesFiveTable(int n) {
  final tens = n * 10;
  final half = tens ~/ 2;
  return Problem(
    trickId: 'g2-times-5',
    prompt: '$n × 5',
    finalAnswer: '$half',
    steps: [
      StepAsk(1, 'What is $n × 10?', '$tens'),
      StepAsk(2, 'What is half of that?', '$half'),
    ],
  );
}

Problem timesTenTable(int n) {
  final product = n * 10;
  return Problem(
    trickId: 'g2-times-10',
    prompt: '$n × 10',
    finalAnswer: '$product',
    steps: [
      StepAsk(1, 'How many tens is that?', '$n'),
      StepAsk(2, 'What is $n × 10?', '$product'),
    ],
  );
}

Problem divideByTwoTable(int n) {
  final total = n * 2;
  return Problem(
    trickId: 'g2-div-2',
    prompt: '$total ÷ 2',
    finalAnswer: '$n',
    steps: [
      StepAsk(1, 'What number doubled is $total?', '$n'),
      StepAsk(2, 'What is $total ÷ 2?', '$n'),
    ],
  );
}

Problem divideByFiveTable(int n) {
  final total = n * 5;
  final doubled = n * 10;
  return Problem(
    trickId: 'g2-div-5',
    prompt: '$total ÷ 5',
    finalAnswer: '$n',
    steps: [
      StepAsk(1, 'What is double $total?', '$doubled'),
      StepAsk(2, 'What is $doubled ÷ 10?', '$n'),
    ],
  );
}

Problem divideByTenTable(int n) {
  final total = n * 10;
  return Problem(
    trickId: 'g2-div-10',
    prompt: '$total ÷ 10',
    finalAnswer: '$n',
    steps: [
      StepAsk(1, 'How many tens are in $total?', '$n'),
      StepAsk(2, 'What is $total ÷ 10?', '$n'),
    ],
  );
}

Problem nearHundredAdd(int a, int b) {
  final first = 100 - a;
  final second = 100 - b;
  final gaps = first + second;
  final sum = 200 - gaps;
  return Problem(
    trickId: 'g2-near-100',
    prompt: '$a + $b',
    finalAnswer: '$sum',
    steps: [
      StepAsk(1, 'How far is $a below 100?', '$first'),
      StepAsk(2, 'How far is $b below 100?', '$second'),
      StepAsk(3, 'What is the sum of those two gaps?', '$gaps'),
      StepAsk(4, 'What is 200 minus that sum?', '$sum'),
    ],
  );
}

Problem nearHundredSub(int minuend, int sub) {
  final gap = 100 - sub;
  final down = minuend - 100;
  final result = down + gap;
  return Problem(
    trickId: 'g2-sub-100',
    prompt: '$minuend − $sub',
    finalAnswer: '$result',
    steps: [
      StepAsk(1, 'How far is $sub below 100?', '$gap'),
      StepAsk(2, 'What is $minuend minus 100?', '$down'),
      StepAsk(3, 'Add the gap back. What is the result?', '$result'),
    ],
  );
}

Problem timesThree(int n) {
  final doubled = n * 2;
  final product = doubled + n;
  return Problem(
    trickId: 'g3-times-3',
    prompt: '$n × 3',
    finalAnswer: '$product',
    steps: [
      StepAsk(1, 'What is $n × 2?', '$doubled'),
      StepAsk(2, 'Add another $n. What is $n × 3?', '$product'),
    ],
  );
}

Problem timesFour(int n) {
  final doubled = n * 2;
  final product = doubled * 2;
  return Problem(
    trickId: 'g3-times-4',
    prompt: '$n × 4',
    finalAnswer: '$product',
    steps: [
      StepAsk(1, 'What is $n × 2?', '$doubled'),
      StepAsk(2, 'Double that. What is $n × 4?', '$product'),
    ],
  );
}

Problem timesEight(int n) {
  final two = n * 2;
  final four = two * 2;
  final eight = four * 2;
  return Problem(
    trickId: 'g3-times-8',
    prompt: '$n × 8',
    finalAnswer: '$eight',
    steps: [
      StepAsk(1, 'What is $n × 2?', '$two'),
      StepAsk(2, 'What is $n × 4?', '$four'),
      StepAsk(3, 'What is $n × 8?', '$eight'),
    ],
  );
}

Problem divideByFourTable(int n) {
  final total = n * 4;
  final half = total ~/ 2;
  return Problem(
    trickId: 'g3-div-4',
    prompt: '$total ÷ 4',
    finalAnswer: '$n',
    steps: [
      StepAsk(1, 'What is half of $total?', '$half'),
      StepAsk(2, 'What is half of $half?', '$n'),
    ],
  );
}

Problem divideByEightTable(int n) {
  final total = n * 8;
  final half = total ~/ 2;
  final quarter = half ~/ 2;
  return Problem(
    trickId: 'g3-div-8',
    prompt: '$total ÷ 8',
    finalAnswer: '$n',
    steps: [
      StepAsk(1, 'What is half of $total?', '$half'),
      StepAsk(2, 'What is half of $half?', '$quarter'),
      StepAsk(3, 'What is half of $quarter?', '$n'),
    ],
  );
}

Problem divideByThreeTable(int n) {
  final total = n * 3;
  final rest = total - 15;
  final extra = rest ~/ 3;
  return Problem(
    trickId: 'g3-div-3',
    prompt: '$total ÷ 3',
    finalAnswer: '$n',
    steps: [
      StepAsk(1, 'What is 5 × 3?', '15'),
      StepAsk(2, 'What is $total − 15?', '$rest'),
      StepAsk(3, 'What is $rest ÷ 3?', '$extra'),
      StepAsk(4, 'What is 5 + $extra?', '$n'),
    ],
  );
}

Problem breakApart(int a, int b) {
  final rest = b - 5;
  final first = a * 5;
  final second = a * rest;
  final product = first + second;
  return Problem(
    trickId: 'g3-break-apart',
    prompt: '$a × $b',
    finalAnswer: '$product',
    steps: [
      StepAsk(1, 'What is $a × 5?', '$first'),
      StepAsk(2, 'What is $a × $rest?', '$second'),
      StepAsk(3, 'What is $first + $second?', '$product'),
    ],
  );
}

Problem timesTens(int digit, int tens) {
  final basic = digit * tens;
  final product = basic * 10;
  return Problem(
    trickId: 'g3-times-tens',
    prompt: '$digit × ${tens * 10}',
    finalAnswer: '$product',
    steps: [
      StepAsk(1, 'What is $digit × $tens?', '$basic'),
      StepAsk(2, 'What is $basic × 10?', '$product'),
    ],
  );
}

Problem teenTimes(int teen, int factor) {
  final tens = 10 * factor;
  final ones = (teen % 10) * factor;
  final product = tens + ones;
  return Problem(
    trickId: 'g3-teen-times',
    prompt: '$teen × $factor',
    finalAnswer: '$product',
    steps: [
      StepAsk(1, 'What is 10 × $factor?', '$tens'),
      StepAsk(2, 'What is ${teen % 10} × $factor?', '$ones'),
      StepAsk(3, 'What is $tens + $ones?', '$product'),
    ],
  );
}

Problem plusHundreds(int n, int hundreds) {
  final have = n ~/ 100;
  final sumHundreds = have + hundreds;
  final sum = n + hundreds * 100;
  return Problem(
    trickId: 'g3-plus-hundreds',
    prompt: '$n + ${hundreds * 100}',
    finalAnswer: '$sum',
    steps: [
      StepAsk(1, 'What is $have + $hundreds?', '$sumHundreds'),
      StepAsk(2, 'What is $n + ${hundreds * 100}?', '$sum'),
    ],
  );
}

Problem minusHundreds(int n, int hundreds) {
  final have = n ~/ 100;
  final left = have - hundreds;
  final result = n - hundreds * 100;
  return Problem(
    trickId: 'g3-minus-hundreds',
    prompt: '$n − ${hundreds * 100}',
    finalAnswer: '$result',
    steps: [
      StepAsk(1, 'What is $have − $hundreds?', '$left'),
      StepAsk(2, 'What is $n − ${hundreds * 100}?', '$result'),
    ],
  );
}

Problem plusOnes(int n, int addend) {
  final digit = n % 10;
  final need = 10 - digit;
  final left = addend - need;
  final sum = n + addend;
  return Problem(
    trickId: 'g3-plus-ones',
    prompt: '$n + $addend',
    finalAnswer: '$sum',
    steps: [
      StepAsk(1, 'How many does $n need to reach the next ten?', '$need'),
      StepAsk(2, 'How many are left from $addend?', '$left'),
      StepAsk(3, 'What is $n + $addend?', '$sum'),
    ],
  );
}

Problem roundToTen(int n) {
  final ones = n % 10;
  final rounded = ones >= 5 ? (n ~/ 10 + 1) * 10 : (n ~/ 10) * 10;
  return Problem(
    trickId: 'g3-round-10',
    prompt: 'round $n to 10',
    finalAnswer: '$rounded',
    steps: [
      StepAsk(1, 'What is the ones digit of $n?', '$ones'),
      StepAsk(2, 'Round $n to the nearest 10.', '$rounded'),
    ],
  );
}

Problem roundToHundred(int n) {
  final remainder = n % 100;
  final rounded = remainder >= 50 ? (n ~/ 100 + 1) * 100 : (n ~/ 100) * 100;
  return Problem(
    trickId: 'g3-round-100',
    prompt: 'round $n to 100',
    finalAnswer: '$rounded',
    steps: [
      StepAsk(1, 'What are the last two digits of $n?', '$remainder'),
      StepAsk(2, 'Round $n to the nearest 100.', '$rounded'),
    ],
  );
}

Problem timesFive(int n) {
  final tens = n * 10;
  final half = tens ~/ 2;
  return Problem(
    trickId: 'g3-times-5',
    prompt: '$n × 5',
    finalAnswer: '$half',
    steps: [
      StepAsk(1, 'What is $n × 10?', '$tens'),
      StepAsk(2, 'What is half of that?', '$half'),
    ],
  );
}

Problem timesEleven(int n) {
  final a = n ~/ 10;
  final b = n % 10;
  final mid = a + b;
  final result = a * 100 + mid * 10 + b;
  return Problem(
    trickId: 'g3-times-11',
    prompt: '$n × 11',
    finalAnswer: '$result',
    steps: [
      StepAsk(1, 'What is $a + $b?', '$mid'),
      StepAsk(2, 'What number has $a, then $mid, then $b?', '$result'),
    ],
  );
}

Problem timesNine(int n) {
  final tens = n * 10;
  final product = tens - n;
  return Problem(
    trickId: 'g4-times-9',
    prompt: '$n × 9',
    finalAnswer: '$product',
    steps: [
      StepAsk(1, 'What is $n × 10?', '$tens'),
      StepAsk(2, 'Subtract $n. What is $n × 9?', '$product'),
    ],
  );
}

Problem timesTwelve(int n) {
  final tens = n * 10;
  final doubled = n * 2;
  final product = tens + doubled;
  return Problem(
    trickId: 'g4-times-12',
    prompt: '$n × 12',
    finalAnswer: '$product',
    steps: [
      StepAsk(1, 'What is $n × 10?', '$tens'),
      StepAsk(2, 'What is $n × 2?', '$doubled'),
      StepAsk(3, 'What is $tens + $doubled?', '$product'),
    ],
  );
}

Problem byDigit(int n, int factor) {
  final tensValue = n ~/ 10 * 10;
  final ones = n % 10;
  final tensProduct = tensValue * factor;
  final onesProduct = ones * factor;
  final product = tensProduct + onesProduct;
  return Problem(
    trickId: 'g4-by-digit',
    prompt: '$n × $factor',
    finalAnswer: '$product',
    steps: [
      StepAsk(1, 'What is $tensValue × $factor?', '$tensProduct'),
      StepAsk(2, 'What is $ones × $factor?', '$onesProduct'),
      StepAsk(3, 'What is $tensProduct + $onesProduct?', '$product'),
    ],
  );
}

Problem threeByDigit(int n, int factor) {
  final hundredsValue = n ~/ 100 * 100;
  final tensValue = (n ~/ 10) % 10 * 10;
  final ones = n % 10;
  final hundredsProduct = hundredsValue * factor;
  final tensProduct = tensValue * factor;
  final onesProduct = ones * factor;
  final product = hundredsProduct + tensProduct + onesProduct;
  return Problem(
    trickId: 'g4-three-by-digit',
    prompt: '$n × $factor',
    finalAnswer: '$product',
    steps: [
      StepAsk(1, 'What is $hundredsValue × $factor?', '$hundredsProduct'),
      StepAsk(2, 'What is $tensValue × $factor?', '$tensProduct'),
      StepAsk(3, 'What is $ones × $factor?', '$onesProduct'),
      StepAsk(
        4,
        'What is $hundredsProduct + $tensProduct + $onesProduct?',
        '$product',
      ),
    ],
  );
}

Problem twoByTwo(int a, int b) {
  final tens = b ~/ 10 * 10;
  final ones = b % 10;
  final first = a * tens;
  final second = a * ones;
  final product = first + second;
  return Problem(
    trickId: 'g4-two-by-two',
    prompt: '$a × $b',
    finalAnswer: '$product',
    steps: [
      StepAsk(1, 'What is $a × $tens?', '$first'),
      StepAsk(2, 'What is $a × $ones?', '$second'),
      StepAsk(3, 'What is $first + $second?', '$product'),
    ],
  );
}

Problem threeFactors(int a, int b, int c) {
  final pair = a * b;
  final product = pair * c;
  return Problem(
    trickId: 'g4-three-factors',
    prompt: '$a × $b × $c',
    finalAnswer: '$product',
    steps: [
      StepAsk(1, 'What is $a × $b?', '$pair'),
      StepAsk(2, 'What is $pair × $c?', '$product'),
    ],
  );
}

Problem timesHundred(int n) {
  final ten = n * 10;
  final hundred = n * 100;
  return Problem(
    trickId: 'g4-times-100',
    prompt: '$n × 100',
    finalAnswer: '$hundred',
    steps: [
      StepAsk(1, 'What is $n × 10?', '$ten'),
      StepAsk(2, 'What is $ten × 10?', '$hundred'),
    ],
  );
}

Problem divideByTen(int n) {
  final tens = n ~/ 10;
  final result = formatNum(n / 10);
  return Problem(
    trickId: 'g4-div-10',
    prompt: '$n ÷ 10',
    finalAnswer: result,
    steps: [
      StepAsk(1, 'How many whole tens are in $n?', '$tens'),
      StepAsk(2, 'What is $n ÷ 10?', result),
    ],
  );
}

Problem divideByHundred(int n) {
  final once = formatNum(n / 10);
  final twice = formatNum(n / 100);
  return Problem(
    trickId: 'g4-div-100',
    prompt: '$n ÷ 100',
    finalAnswer: twice,
    steps: [
      StepAsk(1, 'What is $n ÷ 10?', once),
      StepAsk(2, 'What is that ÷ 10?', twice),
    ],
  );
}

Problem divideChunks(int dividend, int divisor) {
  final tensPart = dividend ~/ 10 * 10 ~/ divisor;
  final onesPart = dividend % 10 ~/ divisor;
  final quotient = tensPart + onesPart;
  return Problem(
    trickId: 'g4-div-digit',
    prompt: '$dividend ÷ $divisor',
    finalAnswer: '$quotient',
    steps: [
      StepAsk(1, 'What is ${dividend ~/ 10 * 10} ÷ $divisor?', '$tensPart'),
      StepAsk(2, 'What is ${dividend % 10} ÷ $divisor?', '$onesPart'),
      StepAsk(3, 'What is $tensPart + $onesPart?', '$quotient'),
    ],
  );
}

Problem plusThousands(int n, int thousands) {
  final have = n ~/ 1000;
  final sumThousands = have + thousands;
  final sum = n + thousands * 1000;
  return Problem(
    trickId: 'g4-plus-1000',
    prompt: '$n + ${thousands * 1000}',
    finalAnswer: '$sum',
    steps: [
      StepAsk(1, 'What is $have + $thousands?', '$sumThousands'),
      StepAsk(2, 'What is $n + ${thousands * 1000}?', '$sum'),
    ],
  );
}

Problem minusThousands(int n, int thousands) {
  final have = n ~/ 1000;
  final left = have - thousands;
  final result = n - thousands * 1000;
  return Problem(
    trickId: 'g4-minus-1000',
    prompt: '$n − ${thousands * 1000}',
    finalAnswer: '$result',
    steps: [
      StepAsk(1, 'What is $have − $thousands?', '$left'),
      StepAsk(2, 'What is $n − ${thousands * 1000}?', '$result'),
    ],
  );
}

Problem roundToThousand(int n) {
  final remainder = n % 1000;
  final rounded = remainder >= 500
      ? (n ~/ 1000 + 1) * 1000
      : (n ~/ 1000) * 1000;
  return Problem(
    trickId: 'g4-round-1000',
    prompt: 'round $n to 1000',
    finalAnswer: '$rounded',
    steps: [
      StepAsk(1, 'What are the last three digits of $n?', '$remainder'),
      StepAsk(2, 'Round $n to the nearest 1000.', '$rounded'),
    ],
  );
}

Problem roundFourToHundred(int n) {
  final remainder = n % 100;
  final rounded = remainder >= 50 ? (n ~/ 100 + 1) * 100 : (n ~/ 100) * 100;
  return Problem(
    trickId: 'g4-round-100',
    prompt: 'round $n to 100',
    finalAnswer: '$rounded',
    steps: [
      StepAsk(1, 'What are the last two digits of $n?', '$remainder'),
      StepAsk(2, 'Round $n to the nearest 100.', '$rounded'),
    ],
  );
}

Problem timesElevenCarry(int n) {
  final a = n ~/ 10;
  final b = n % 10;
  final sum = a + b;
  final mid = sum % 10;
  final result = (a + sum ~/ 10) * 100 + mid * 10 + b;
  return Problem(
    trickId: 'g4-times-11-carry',
    prompt: '$n × 11',
    finalAnswer: '$result',
    steps: [
      StepAsk(1, 'What is $a + $b?', '$sum'),
      StepAsk(2, 'What is the ones digit of that sum?', '$mid'),
      StepAsk(3, 'What is the whole product?', '$result'),
    ],
  );
}

Problem complements(int tens, int x, int y) {
  final a = tens * 10 + x;
  final b = tens * 10 + y;
  final front = tens * (tens + 1);
  final back = x * y;
  final result = front * 100 + back;
  return Problem(
    trickId: 'g4-complements',
    prompt: '$a × $b',
    finalAnswer: '$result',
    steps: [
      StepAsk(1, 'What is $x + $y?', '${x + y}'),
      StepAsk(2, 'What is $tens × ${tens + 1}?', '$front'),
      StepAsk(3, 'What is $x × $y?', '$back'),
      StepAsk(4, 'Join them. What is the product?', '$result'),
    ],
  );
}

Problem squareEndsFive(int tens) {
  final n = tens * 10 + 5;
  final front = tens * (tens + 1);
  final result = front * 100 + 25;
  return Problem(
    trickId: 'g4-square-5',
    prompt: '$n²',
    finalAnswer: '$result',
    steps: [
      StepAsk(1, 'What is $tens × ${tens + 1}?', '$front'),
      StepAsk(2, 'Write that in front of 25. What is the square?', '$result'),
    ],
  );
}

Problem divideByFive(int n) {
  final doubled = n * 2;
  final result = formatNum(doubled / 10);
  return Problem(
    trickId: 'g3-div-5',
    prompt: '$n ÷ 5',
    finalAnswer: result,
    steps: [
      StepAsk(1, 'What is $n × 2?', '$doubled'),
      StepAsk(2, 'Divide that by 10. What do you get?', result),
    ],
  );
}

Problem divideByTwentyFive(int n) {
  final quad = n * 4;
  final result = formatNum(quad / 100);
  return Problem(
    trickId: 'g4-div-25',
    prompt: '$n ÷ 25',
    finalAnswer: result,
    steps: [
      StepAsk(1, 'What is $n × 4?', '$quad'),
      StepAsk(2, 'Divide that by 100. What do you get?', result),
    ],
  );
}

Problem decimalTimesTen(int tenths) {
  final shown = formatNum(tenths / 10);
  final whole = tenths ~/ 10;
  final frac = tenths % 10;
  final wholeProduct = whole * 10;
  final product = tenths;
  return Problem(
    trickId: 'g5-decimal-times-10',
    prompt: '$shown × 10',
    finalAnswer: '$product',
    steps: [
      StepAsk(1, 'What is $whole × 10?', '$wholeProduct'),
      StepAsk(2, 'The $frac tenths become how many ones?', '$frac'),
      StepAsk(3, 'What is $wholeProduct + $frac?', '$product'),
    ],
  );
}

Problem decimalTimesHundred(int tenths) {
  final shown = formatNum(tenths / 10);
  final whole = tenths ~/ 10;
  final frac = tenths % 10;
  final wholeProduct = whole * 100;
  final fracProduct = frac * 10;
  final product = tenths * 10;
  return Problem(
    trickId: 'g5-decimal-times-100',
    prompt: '$shown × 100',
    finalAnswer: '$product',
    steps: [
      StepAsk(1, 'What is $whole × 100?', '$wholeProduct'),
      StepAsk(2, 'The $frac tenths become how many?', '$fracProduct'),
      StepAsk(3, 'What is $wholeProduct + $fracProduct?', '$product'),
    ],
  );
}

Problem decimalDivideTen(int tenths) {
  final shown = formatNum(tenths / 10);
  final whole = tenths ~/ 10;
  final frac = tenths % 10;
  final wholePart = formatNum(whole / 10);
  final fracPart = formatNum(frac / 100);
  final result = formatNum(tenths / 100);
  return Problem(
    trickId: 'g5-decimal-div-10',
    prompt: '$shown ÷ 10',
    finalAnswer: result,
    steps: [
      StepAsk(1, 'What is $whole ÷ 10?', wholePart),
      StepAsk(2, 'What is $frac ÷ 100?', fracPart),
      StepAsk(3, 'What is $wholePart + $fracPart?', result),
    ],
  );
}

Problem divideByThousand(int n) {
  final once = formatNum(n / 10);
  final twice = formatNum(n / 100);
  final thrice = formatNum(n / 1000);
  return Problem(
    trickId: 'g5-div-1000',
    prompt: '$n ÷ 1000',
    finalAnswer: thrice,
    steps: [
      StepAsk(1, 'What is $n ÷ 10?', once),
      StepAsk(2, 'What is that ÷ 10?', twice),
      StepAsk(3, 'What is that ÷ 10?', thrice),
    ],
  );
}

Problem addTenths(int a, int b) {
  final left = formatNum(a / 10);
  final right = formatNum(b / 10);
  final tenths = a % 10 + b % 10;
  final carry = tenths ~/ 10;
  final sum = formatNum((a + b) / 10);
  return Problem(
    trickId: 'g5-add-tenths',
    prompt: '$left + $right',
    finalAnswer: sum,
    steps: [
      StepAsk(1, 'What is ${a % 10} + ${b % 10}?', '$tenths'),
      StepAsk(2, 'How many ones does $tenths tenths make?', '$carry'),
      StepAsk(3, 'What is $left + $right?', sum),
    ],
  );
}

Problem subTenths(int a, int b) {
  final left = formatNum(a / 10);
  final right = formatNum(b / 10);
  final tenthsLeft = a % 10 + 10 - b % 10;
  final onesLeft = a ~/ 10 - 1 - b ~/ 10;
  final result = formatNum((a - b) / 10);
  return Problem(
    trickId: 'g5-sub-tenths',
    prompt: '$left − $right',
    finalAnswer: result,
    steps: [
      StepAsk(1, 'What is ${a % 10 + 10} − ${b % 10}?', '$tenthsLeft'),
      StepAsk(2, 'What is ${a ~/ 10 - 1} − ${b ~/ 10}?', '$onesLeft'),
      StepAsk(3, 'What is $left − $right?', result),
    ],
  );
}

Problem tenthsTimes(int tenths, int factor) {
  final shown = formatNum(tenths / 10);
  final productTenths = tenths * factor;
  final product = formatNum(productTenths / 10);
  return Problem(
    trickId: 'g5-tenths-times',
    prompt: '$shown × $factor',
    finalAnswer: product,
    steps: [
      StepAsk(1, 'What is $tenths × $factor?', '$productTenths'),
      StepAsk(2, 'How many ones is $productTenths tenths?', product),
    ],
  );
}

Problem halfOf(int n) {
  final tens = n ~/ 10 * 10;
  final ones = n % 10;
  final halfTens = tens ~/ 2;
  final halfOnes = ones ~/ 2;
  final half = n ~/ 2;
  return Problem(
    trickId: 'g5-half',
    prompt: '1/2 × $n',
    finalAnswer: '$half',
    steps: [
      StepAsk(1, 'What is half of $tens?', '$halfTens'),
      StepAsk(2, 'What is half of $ones?', '$halfOnes'),
      StepAsk(3, 'What is $halfTens + $halfOnes?', '$half'),
    ],
  );
}

Problem fractionOf(int numerator, int denominator, int whole) {
  final part = whole ~/ denominator;
  final answer = part * numerator;
  return Problem(
    trickId: 'g5-fraction-of',
    prompt: '$numerator/$denominator × $whole',
    finalAnswer: '$answer',
    steps: [
      StepAsk(1, 'What is 1/$denominator of $whole?', '$part'),
      StepAsk(2, 'What is $part × $numerator?', '$answer'),
    ],
  );
}

Problem percent50(int dollars) {
  final half = formatNum(dollars / 2);
  return Problem(
    trickId: 'g5-percent-50',
    prompt: '50% of \$$dollars',
    finalAnswer: half,
    steps: [
      StepAsk(1, 'What number do you divide the price by?', '2'),
      StepAsk(2, 'What is $dollars ÷ 2?', half),
    ],
  );
}

Problem percent25(int dollars) {
  final half = formatNum(dollars / 2);
  final quarter = formatNum(dollars / 4);
  return Problem(
    trickId: 'g5-percent-25',
    prompt: '25% of \$$dollars',
    finalAnswer: quarter,
    steps: [
      StepAsk(1, 'What is half of $dollars?', half),
      StepAsk(2, 'What is half of $half?', quarter),
    ],
  );
}

Problem percent20(int dollars) {
  final ten = formatNum(dollars / 10);
  final twenty = formatNum(dollars / 5);
  return Problem(
    trickId: 'g5-percent-20',
    prompt: '20% of \$$dollars',
    finalAnswer: twenty,
    steps: [
      StepAsk(1, 'What is 10% of \$$dollars?', ten),
      StepAsk(2, 'What is $ten × 2?', twenty),
    ],
  );
}

Problem percent75(int dollars) {
  final half = formatNum(dollars / 2);
  final quarter = formatNum(dollars / 4);
  final three = formatNum(dollars * 3 / 4);
  return Problem(
    trickId: 'g5-percent-75',
    prompt: '75% of \$$dollars',
    finalAnswer: three,
    steps: [
      StepAsk(1, 'What is 50% of \$$dollars?', half),
      StepAsk(2, 'What is 25% of \$$dollars?', quarter),
      StepAsk(3, 'What is $half + $quarter?', three),
    ],
  );
}

Problem roundDecimal(int tenths) {
  final shown = formatNum(tenths / 10);
  final digit = tenths % 10;
  final rounded = digit >= 5 ? tenths ~/ 10 + 1 : tenths ~/ 10;
  return Problem(
    trickId: 'g5-round-whole',
    prompt: 'round $shown to 1',
    finalAnswer: '$rounded',
    steps: [
      StepAsk(1, 'What is the tenths digit of $shown?', '$digit'),
      StepAsk(2, 'Round $shown to the nearest whole number.', '$rounded'),
    ],
  );
}

Problem roundToTenth(int hundredths) {
  final shown = formatNum(hundredths / 100);
  final digit = hundredths % 10;
  final roundedHundredths = digit >= 5
      ? (hundredths ~/ 10 + 1) * 10
      : (hundredths ~/ 10) * 10;
  final rounded = formatNum(roundedHundredths / 100);
  return Problem(
    trickId: 'g5-round-tenth',
    prompt: 'round $shown to 0.1',
    finalAnswer: rounded,
    steps: [
      StepAsk(1, 'What is the hundredths digit of $shown?', '$digit'),
      StepAsk(2, 'Round $shown to the nearest tenth.', rounded),
    ],
  );
}

Problem squareTeen(int n) {
  final ones = n % 10;
  final cross = 20 * ones;
  final squareOnes = ones * ones;
  final result = 100 + cross + squareOnes;
  return Problem(
    trickId: 'g5-square-teen',
    prompt: '$n²',
    finalAnswer: '$result',
    steps: [
      StepAsk(1, 'What is 20 × $ones?', '$cross'),
      StepAsk(2, 'What is $ones × $ones?', '$squareOnes'),
      StepAsk(3, 'What is 100 + $cross + $squareOnes?', '$result'),
    ],
  );
}

Problem cube(int n) {
  final square = n * n;
  final cubed = square * n;
  return Problem(
    trickId: 'g5-cube',
    prompt: '$n³',
    finalAnswer: '$cubed',
    steps: [
      StepAsk(1, 'What is $n × $n?', '$square'),
      StepAsk(2, 'What is $square × $n?', '$cubed'),
    ],
  );
}

Problem timesFifty(int n) {
  final hundred = n * 100;
  final half = hundred ~/ 2;
  return Problem(
    trickId: 'g5-times-50',
    prompt: '$n × 50',
    finalAnswer: '$half',
    steps: [
      StepAsk(1, 'What is $n × 100?', '$hundred'),
      StepAsk(2, 'What is half of $hundred?', '$half'),
    ],
  );
}

Problem timesTwentyFive(int n) {
  final hundred = n * 100;
  final half = hundred ~/ 2;
  final quarter = half ~/ 2;
  return Problem(
    trickId: 'g5-times-25',
    prompt: '$n × 25',
    finalAnswer: '$quarter',
    steps: [
      StepAsk(1, 'What is $n × 100?', '$hundred'),
      StepAsk(2, 'What is half of $hundred?', '$half'),
      StepAsk(3, 'What is half of $half?', '$quarter'),
    ],
  );
}

Problem percentOf(int rate, int dollars) {
  if (rate == 10) {
    final part = formatNum(dollars / 10);
    return Problem(
      trickId: 'g5-percent-10',
      prompt: '10% of \$$dollars',
      finalAnswer: part,
      steps: [
        StepAsk(1, 'What number do you divide the price by?', '10'),
        StepAsk(2, 'What is $dollars ÷ 10?', part),
      ],
    );
  }
  if (rate == 5) {
    final ten = formatNum(dollars / 10);
    final half = formatNum(dollars / 20);
    return Problem(
      trickId: 'g5-percent-5',
      prompt: '5% of \$$dollars',
      finalAnswer: half,
      steps: [
        StepAsk(1, 'What is 10% of \$$dollars?', ten),
        StepAsk(2, 'What is half of that?', half),
      ],
    );
  }
  final part = formatNum(dollars / 100);
  return Problem(
    trickId: 'g5-percent-1',
    prompt: '1% of \$$dollars',
    finalAnswer: part,
    steps: [
      StepAsk(1, 'What number do you divide the price by?', '100'),
      StepAsk(2, 'What is $dollars ÷ 100?', part),
    ],
  );
}

Problem buildFixed(String trickId, Map<String, int> args) {
  switch (trickId) {
    case 'k-one-more':
      return oneMore(args['n']!);
    case 'k-one-less':
      return oneLess(args['n']!);
    case 'k-count-on':
      return countOn(args['start']!, args['hops']!);
    case 'k-count-back':
      return countBack(args['start']!, args['hops']!);
    case 'k-pairs-5':
      return pairsToFive(args['n']!);
    case 'k-pairs-10':
      return pairsToTen(args['n']!);
    case 'k-doubles':
      return doublesTo(args['n']!);
    case 'k-part-whole':
      return partsOfWhole(args['whole']!, args['part']!);
    case 'g1-doubles':
      return gradeOneDoubles(args['n']!);
    case 'g1-near-doubles':
      return nearDoubles(args['n']!);
    case 'g1-make-10':
      return makeTen(args['a']!, args['b']!);
    case 'g1-add-20':
      return makeTen(args['a']!, args['b']!, id: trickId);
    case 'g1-pairs-20':
      return pairsToTwenty(args['n']!);
    case 'g1-think-add':
      return thinkAddition(args['total']!, args['part']!);
    case 'g1-ten-more':
      return tenMore(args['n']!);
    case 'g1-ten-less':
      return tenLess(args['n']!);
    case 'g1-add-tens':
      return addTens(args['a']!, args['b']!);
    case 'g1-sub-tens':
      return subTens(args['a']!, args['b']!);
    case 'g2-bridge-ten':
      return bridgeNextTen(args['n']!, args['b']!);
    case 'g2-plus-tens':
      return plusTens(args['n']!, args['t']!);
    case 'g2-minus-tens':
      return minusTens(args['n']!, args['t']!);
    case 'g2-bridge-back':
      return bridgeBackTen(args['n']!, args['b']!);
    case 'g2-pairs-100':
      return pairsToHundred(args['t']!);
    case 'g2-three-add':
      return threeWithTen(args['pair']!, args['extra']!);
    case 'g2-near-100':
      return nearHundredAdd(args['a']!, args['b']!);
    case 'g2-sub-100':
      return nearHundredSub(args['a']!, args['b']!);
    case 'g2-hundred-more':
      return hundredMore(args['n']!);
    case 'g2-hundred-less':
      return hundredLess(args['n']!);
    case 'g2-times-2':
      return timesTwo(args['n']!);
    case 'g2-times-5':
      return timesFiveTable(args['n']!);
    case 'g2-times-10':
      return timesTenTable(args['n']!);
    case 'g2-div-2':
      return divideByTwoTable(args['n']!);
    case 'g2-div-5':
      return divideByFiveTable(args['n']!);
    case 'g2-div-10':
      return divideByTenTable(args['n']!);
    case 'g3-times-3':
      return timesThree(args['n']!);
    case 'g3-times-4':
      return timesFour(args['n']!);
    case 'g3-times-8':
      return timesEight(args['n']!);
    case 'g3-div-4':
      return divideByFourTable(args['n']!);
    case 'g3-div-8':
      return divideByEightTable(args['n']!);
    case 'g3-div-3':
      return divideByThreeTable(args['n']!);
    case 'g3-break-apart':
      return breakApart(args['a']!, args['b']!);
    case 'g3-times-tens':
      return timesTens(args['d']!, args['t']!);
    case 'g3-teen-times':
      return teenTimes(args['n']!, args['f']!);
    case 'g3-plus-hundreds':
      return plusHundreds(args['n']!, args['h']!);
    case 'g3-minus-hundreds':
      return minusHundreds(args['n']!, args['h']!);
    case 'g3-plus-ones':
      return plusOnes(args['n']!, args['b']!);
    case 'g3-round-10':
      return roundToTen(args['n']!);
    case 'g3-round-100':
      return roundToHundred(args['n']!);
    case 'g3-times-5':
      return timesFive(args['n']!);
    case 'g3-times-11':
      return timesEleven(args['n']!);
    case 'g3-div-5':
      return divideByFive(args['n']!);
    case 'g4-times-9':
      return timesNine(args['n']!);
    case 'g4-times-12':
      return timesTwelve(args['n']!);
    case 'g4-by-digit':
      return byDigit(args['n']!, args['f']!);
    case 'g4-three-by-digit':
      return threeByDigit(args['n']!, args['f']!);
    case 'g4-two-by-two':
      return twoByTwo(args['a']!, args['b']!);
    case 'g4-three-factors':
      return threeFactors(args['a']!, args['b']!, args['c']!);
    case 'g4-times-100':
      return timesHundred(args['n']!);
    case 'g4-div-10':
      return divideByTen(args['n']!);
    case 'g4-div-100':
      return divideByHundred(args['n']!);
    case 'g4-div-digit':
      return divideChunks(args['n']!, args['d']!);
    case 'g4-plus-1000':
      return plusThousands(args['n']!, args['t']!);
    case 'g4-minus-1000':
      return minusThousands(args['n']!, args['t']!);
    case 'g4-round-1000':
      return roundToThousand(args['n']!);
    case 'g4-round-100':
      return roundFourToHundred(args['n']!);
    case 'g4-times-11-carry':
      return timesElevenCarry(args['n']!);
    case 'g4-complements':
      return complements(args['t']!, args['x']!, args['y']!);
    case 'g4-square-5':
      return squareEndsFive(args['t']!);
    case 'g4-div-25':
      return divideByTwentyFive(args['n']!);
    case 'g5-decimal-times-10':
      return decimalTimesTen(args['n']!);
    case 'g5-decimal-times-100':
      return decimalTimesHundred(args['n']!);
    case 'g5-decimal-div-10':
      return decimalDivideTen(args['n']!);
    case 'g5-div-1000':
      return divideByThousand(args['n']!);
    case 'g5-add-tenths':
      return addTenths(args['a']!, args['b']!);
    case 'g5-sub-tenths':
      return subTenths(args['a']!, args['b']!);
    case 'g5-tenths-times':
      return tenthsTimes(args['n']!, args['f']!);
    case 'g5-half':
      return halfOf(args['n']!);
    case 'g5-fraction-of':
      return fractionOf(args['p']!, args['q']!, args['n']!);
    case 'g5-percent-50':
      return percent50(args['n']!);
    case 'g5-percent-25':
      return percent25(args['n']!);
    case 'g5-percent-20':
      return percent20(args['n']!);
    case 'g5-percent-75':
      return percent75(args['n']!);
    case 'g5-round-whole':
      return roundDecimal(args['n']!);
    case 'g5-round-tenth':
      return roundToTenth(args['n']!);
    case 'g5-square-teen':
      return squareTeen(args['n']!);
    case 'g5-cube':
      return cube(args['n']!);
    case 'g5-times-50':
      return timesFifty(args['n']!);
    case 'g5-times-25':
      return timesTwentyFive(args['n']!);
    case 'g5-percent-10':
      return percentOf(10, args['n']!);
    case 'g5-percent-5':
      return percentOf(5, args['n']!);
    case 'g5-percent-1':
      return percentOf(1, args['n']!);
    default:
      throw ArgumentError('Unknown trick $trickId');
  }
}

final trickIds = [
  'k-one-more',
  'k-one-less',
  'k-count-on',
  'k-count-back',
  'k-pairs-5',
  'k-pairs-10',
  'k-doubles',
  'k-part-whole',
  'g1-doubles',
  'g1-near-doubles',
  'g1-make-10',
  'g1-add-20',
  'g1-pairs-20',
  'g1-think-add',
  'g1-ten-more',
  'g1-ten-less',
  'g1-add-tens',
  'g1-sub-tens',
  'g2-bridge-ten',
  'g2-plus-tens',
  'g2-minus-tens',
  'g2-bridge-back',
  'g2-pairs-100',
  'g2-three-add',
  'g2-near-100',
  'g2-sub-100',
  'g2-hundred-more',
  'g2-hundred-less',
  'g2-times-2',
  'g2-times-5',
  'g2-times-10',
  'g2-div-2',
  'g2-div-5',
  'g2-div-10',
  'g3-times-3',
  'g3-times-4',
  'g3-times-8',
  'g3-div-4',
  'g3-div-8',
  'g3-div-3',
  'g3-break-apart',
  'g3-times-tens',
  'g3-teen-times',
  'g3-plus-hundreds',
  'g3-minus-hundreds',
  'g3-plus-ones',
  'g3-round-10',
  'g3-round-100',
  'g3-times-5',
  'g3-times-11',
  'g3-div-5',
  'g4-times-9',
  'g4-times-12',
  'g4-by-digit',
  'g4-three-by-digit',
  'g4-two-by-two',
  'g4-three-factors',
  'g4-times-100',
  'g4-div-10',
  'g4-div-100',
  'g4-div-digit',
  'g4-plus-1000',
  'g4-minus-1000',
  'g4-round-1000',
  'g4-round-100',
  'g4-times-11-carry',
  'g4-complements',
  'g4-square-5',
  'g4-div-25',
  'g5-decimal-times-10',
  'g5-decimal-times-100',
  'g5-decimal-div-10',
  'g5-div-1000',
  'g5-add-tenths',
  'g5-sub-tenths',
  'g5-tenths-times',
  'g5-half',
  'g5-fraction-of',
  'g5-percent-50',
  'g5-percent-25',
  'g5-percent-20',
  'g5-percent-75',
  'g5-round-whole',
  'g5-round-tenth',
  'g5-square-teen',
  'g5-cube',
  'g5-times-50',
  'g5-times-25',
  'g5-percent-10',
  'g5-percent-5',
  'g5-percent-1',
];

Problem generateTrick(
  String trickId, {
  required bool standard,
  required Random rng,
  bool guided = false,
  bool review = false,
  int? reviewSlot,
}) {
  final problem = switch (trickId) {
    'k-one-more' => oneMore(standard ? rng.nextInt(10) : rng.nextInt(5)),
    'k-one-less' => oneLess(
      standard ? 1 + rng.nextInt(10) : 1 + rng.nextInt(5),
    ),
    'k-count-on' => _countOn(rng, standard),
    'k-count-back' => _countBack(rng, standard),
    'k-pairs-5' => pairsToFive(standard ? rng.nextInt(6) : 1 + rng.nextInt(3)),
    'k-pairs-10' => pairsToTen(standard ? rng.nextInt(10) : 1 + rng.nextInt(5)),
    'k-doubles' => doublesTo(
      standard ? 1 + rng.nextInt(5) : 1 + rng.nextInt(2),
    ),
    'k-part-whole' => _partWhole(rng, standard),
    'g1-doubles' => gradeOneDoubles(
      standard ? 6 + rng.nextInt(5) : 6 + rng.nextInt(2),
    ),
    'g1-near-doubles' => nearDoubles(
      standard ? 5 + rng.nextInt(5) : 5 + rng.nextInt(2),
    ),
    'g1-make-10' => _bridgePair(rng, standard, eightOrNine: !standard),
    'g1-add-20' => _bridgePair(
      rng,
      standard,
      eightOrNine: !standard,
      id: 'g1-add-20',
    ),
    'g1-pairs-20' => pairsToTwenty(
      standard ? rng.nextInt(21) : 10 + rng.nextInt(6),
    ),
    'g1-think-add' => _thinkAdd(rng, standard),
    'g1-ten-more' => tenMore(
      standard ? 10 + rng.nextInt(81) : 10 + rng.nextInt(31),
    ),
    'g1-ten-less' => tenLess(
      standard ? 10 + rng.nextInt(90) : 10 + rng.nextInt(31),
    ),
    'g1-add-tens' => _addTens(rng, standard),
    'g1-sub-tens' => _subTens(rng, standard),
    'g2-bridge-ten' => _bridgeNextTen(rng, standard),
    'g2-plus-tens' => _plusTens(rng, standard),
    'g2-minus-tens' => _minusTens(rng, standard),
    'g2-bridge-back' => _bridgeBack(rng, standard),
    'g2-pairs-100' => pairsToHundred(
      standard ? rng.nextInt(11) : 2 + rng.nextInt(5),
    ),
    'g2-three-add' => threeWithTen(
      1 + rng.nextInt(9),
      standard ? 1 + rng.nextInt(9) : 1 + rng.nextInt(5),
    ),
    'g2-near-100' => nearHundredAdd(
      standard ? 91 + rng.nextInt(9) : 95 + rng.nextInt(5),
      standard ? 91 + rng.nextInt(9) : 95 + rng.nextInt(5),
    ),
    'g2-sub-100' => nearHundredSub(
      (standard ? 100 : 100) + rng.nextInt(standard ? 100 : 31),
      91 + rng.nextInt(9),
    ),
    'g2-hundred-more' => hundredMore(
      standard ? 100 + rng.nextInt(801) : 100 + rng.nextInt(201),
    ),
    'g2-hundred-less' => hundredLess(
      standard ? 100 + rng.nextInt(900) : 100 + rng.nextInt(100),
    ),
    'g2-times-2' => timesTwo(
      standard ? 1 + rng.nextInt(10) : 1 + rng.nextInt(5),
    ),
    'g2-times-5' => timesFiveTable(
      standard ? 1 + rng.nextInt(10) : 1 + rng.nextInt(5),
    ),
    'g2-times-10' => timesTenTable(
      standard ? 1 + rng.nextInt(10) : 1 + rng.nextInt(5),
    ),
    'g2-div-2' => divideByTwoTable(
      standard ? 1 + rng.nextInt(10) : 1 + rng.nextInt(5),
    ),
    'g2-div-5' => divideByFiveTable(
      standard ? 1 + rng.nextInt(10) : 1 + rng.nextInt(5),
    ),
    'g2-div-10' => divideByTenTable(
      standard ? 1 + rng.nextInt(10) : 1 + rng.nextInt(5),
    ),
    'g3-times-3' => timesThree(
      standard ? 1 + rng.nextInt(10) : 1 + rng.nextInt(5),
    ),
    'g3-times-4' => timesFour(
      standard ? 1 + rng.nextInt(10) : 1 + rng.nextInt(5),
    ),
    'g3-times-8' => timesEight(
      standard ? 1 + rng.nextInt(10) : 1 + rng.nextInt(5),
    ),
    'g3-div-4' => divideByFourTable(
      standard ? 1 + rng.nextInt(10) : 1 + rng.nextInt(5),
    ),
    'g3-div-8' => divideByEightTable(
      standard ? 1 + rng.nextInt(10) : 1 + rng.nextInt(5),
    ),
    'g3-div-3' => divideByThreeTable(
      standard ? 5 + rng.nextInt(6) : 5 + rng.nextInt(3),
    ),
    'g3-break-apart' => breakApart(
      standard ? 2 + rng.nextInt(8) : 2 + rng.nextInt(4),
      standard ? 6 + rng.nextInt(4) : 6 + rng.nextInt(2),
    ),
    'g3-times-tens' => timesTens(
      standard ? 2 + rng.nextInt(8) : 2 + rng.nextInt(4),
      standard ? 2 + rng.nextInt(8) : 2 + rng.nextInt(4),
    ),
    'g3-teen-times' => teenTimes(
      standard ? 11 + rng.nextInt(9) : 11 + rng.nextInt(5),
      standard ? 2 + rng.nextInt(4) : 2 + rng.nextInt(2),
    ),
    'g3-plus-hundreds' => _plusHundreds(rng, standard),
    'g3-minus-hundreds' => _minusHundreds(rng, standard),
    'g3-plus-ones' => _plusOnes(rng, standard),
    'g3-round-10' => _roundTen(rng, standard),
    'g3-round-100' => _roundHundred(rng, standard),
    'g3-times-5' => timesFive(
      standard ? 12 + rng.nextInt(88) : 10 + rng.nextInt(31),
    ),
    'g3-times-11' => timesEleven(_eleven(rng, standard, carry: false)),
    'g3-div-5' => divideByFive(
      standard ? 10 + rng.nextInt(90) : 5 * (2 + rng.nextInt(8)),
    ),
    'g4-times-9' => timesNine(
      standard ? 2 + rng.nextInt(11) : 2 + rng.nextInt(5),
    ),
    'g4-times-12' => timesTwelve(
      standard ? 2 + rng.nextInt(11) : 2 + rng.nextInt(5),
    ),
    'g4-by-digit' => _byDigit(rng, standard),
    'g4-three-by-digit' => _threeByDigit(rng, standard),
    'g4-two-by-two' => _twoByTwo(rng, standard),
    'g4-three-factors' => _threeFactors(rng, standard),
    'g4-times-100' => timesHundred(
      standard ? 10 + rng.nextInt(90) : 10 + rng.nextInt(31),
    ),
    'g4-div-10' => _divideByTen(rng, standard),
    'g4-div-100' => divideByHundred(
      standard ? 1 + rng.nextInt(99) : 1 + rng.nextInt(20),
    ),
    'g4-div-digit' => _divideChunks(rng, standard),
    'g4-plus-1000' => _plusThousands(rng, standard),
    'g4-minus-1000' => _minusThousands(rng, standard),
    'g4-round-1000' => _roundThousand(rng, standard),
    'g4-round-100' => _roundFourHundred(rng, standard),
    'g4-times-11-carry' => timesElevenCarry(
      _eleven(rng, standard, carry: true),
    ),
    'g4-complements' => _complement(rng, standard),
    'g4-square-5' => squareEndsFive(
      standard ? 1 + rng.nextInt(9) : 1 + rng.nextInt(4),
    ),
    'g4-div-25' => divideByTwentyFive(
      standard ? 5 * (1 + rng.nextInt(50)) : 25 * (1 + rng.nextInt(5)),
    ),
    'g5-decimal-times-10' => _decimalShift(rng, standard, times: true),
    'g5-decimal-times-100' => _decimalShift(
      rng,
      standard,
      times: true,
      hundred: true,
    ),
    'g5-decimal-div-10' => _decimalShift(rng, standard, times: false),
    'g5-div-1000' => divideByThousand(
      (1 + rng.nextInt(standard ? 500 : 40)) * 10,
    ),
    'g5-add-tenths' => _addTenths(rng, standard),
    'g5-sub-tenths' => _subTenths(rng, standard),
    'g5-tenths-times' => _tenthsTimes(rng, standard),
    'g5-half' => _half(rng, standard),
    'g5-fraction-of' => _fractionOf(rng, standard),
    'g5-percent-50' => percent50(_percentAmount(rng, standard)),
    'g5-percent-25' => percent25(_percentAmount(rng, standard)),
    'g5-percent-20' => percent20(_percentAmount(rng, standard)),
    'g5-percent-75' => percent75(_percentAmount(rng, standard)),
    'g5-round-whole' => _roundWhole(rng, standard),
    'g5-round-tenth' => _roundTenth(rng, standard),
    'g5-square-teen' => _squareTeen(rng, standard),
    'g5-cube' => cube(standard ? 2 + rng.nextInt(9) : 2 + rng.nextInt(4)),
    'g5-times-50' => timesFifty(
      standard ? 2 + rng.nextInt(39) : 2 + rng.nextInt(11),
    ),
    'g5-times-25' => timesTwentyFive(
      standard ? 2 + rng.nextInt(39) : 2 + rng.nextInt(11),
    ),
    'g5-percent-10' => percentOf(10, _dollars(rng, standard, rate: 10)),
    'g5-percent-5' => percentOf(5, _dollars(rng, standard, rate: 5)),
    'g5-percent-1' => percentOf(1, _dollars(rng, standard, rate: 1)),
    _ => throw ArgumentError('Unknown trick $trickId'),
  };
  return problem.copyWith(
    guided: guided,
    review: review,
    reviewSlot: reviewSlot,
  );
}

Problem _bridgeNextTen(Random rng, bool standard) {
  final tens = standard ? 1 + rng.nextInt(8) : 1 + rng.nextInt(3);
  final digit = standard ? 1 + rng.nextInt(8) : 5 + rng.nextInt(4);
  final need = 10 - digit;
  final add = need + rng.nextInt(10 - need);
  return bridgeNextTen(tens * 10 + digit, add);
}

Problem _plusTens(Random rng, bool standard) {
  final n = standard ? 10 + rng.nextInt(80) : 10 + rng.nextInt(30);
  final room = 9 - n ~/ 10;
  return plusTens(n, 1 + rng.nextInt(room));
}

Problem _minusTens(Random rng, bool standard) {
  final tens = standard ? 1 + rng.nextInt(9) : 1 + rng.nextInt(4);
  final n = tens * 10 + rng.nextInt(10);
  return minusTens(n, 1 + rng.nextInt(tens));
}

Problem _bridgeBack(Random rng, bool standard) {
  final tens = standard ? 1 + rng.nextInt(8) : 1 + rng.nextInt(3);
  final digit = standard ? rng.nextInt(9) : rng.nextInt(4);
  final sub = digit + 1 + rng.nextInt(9 - digit);
  return bridgeBackTen(tens * 10 + digit, sub);
}

Problem _thinkAdd(Random rng, bool standard) {
  final total = standard ? 11 + rng.nextInt(8) : 11 + rng.nextInt(4);
  final low = max(2, total - 9);
  final high = min(9, total - 2);
  final part = low + rng.nextInt(high - low + 1);
  return thinkAddition(total, part);
}

Problem _addTens(Random rng, bool standard) {
  final a = standard ? 1 + rng.nextInt(8) : 1 + rng.nextInt(4);
  final room = 9 - a;
  final b = 1 + rng.nextInt(room);
  return addTens(a, b);
}

Problem _subTens(Random rng, bool standard) {
  final a = standard ? 1 + rng.nextInt(9) : 1 + rng.nextInt(4);
  final b = 1 + rng.nextInt(a);
  return subTens(a, b);
}

Problem _countOn(Random rng, bool standard) {
  if (!standard) return countOn(2 + rng.nextInt(2), 2);
  final hops = rng.nextBool() ? 3 : 2;
  final start = hops + rng.nextInt(11 - 2 * hops);
  return countOn(start, hops);
}

Problem _countBack(Random rng, bool standard) {
  if (!standard) return countBack(2 + rng.nextInt(4), 2);
  final hops = rng.nextBool() ? 3 : 2;
  final start = hops + rng.nextInt(11 - hops);
  return countBack(start, hops);
}

Problem _partWhole(Random rng, bool standard) {
  final whole = standard ? 6 + rng.nextInt(4) : 6 + rng.nextInt(2);
  final part = 1 + rng.nextInt(whole - 1);
  return partsOfWhole(whole, part);
}

Problem _bridgePair(
  Random rng,
  bool standard, {
  required bool eightOrNine,
  String id = 'g1-make-10',
}) {
  var a = eightOrNine
      ? (rng.nextBool() ? 8 : 9)
      : (standard ? 2 + rng.nextInt(8) : 6 + rng.nextInt(4));
  var low = 11 - a;
  if (low > 9) {
    a = 8;
    low = 3;
  }
  final b = low + rng.nextInt(10 - low);
  return makeTen(a, b, id: id);
}

int _eleven(Random rng, bool standard, {required bool carry}) {
  final tens = carry
      ? (standard ? 2 + rng.nextInt(8) : 2 + rng.nextInt(3))
      : (standard ? 1 + rng.nextInt(8) : 1 + rng.nextInt(3));
  if (carry) {
    final onesLow = max(0, 10 - tens);
    return tens * 10 + onesLow + rng.nextInt(10 - onesLow);
  }
  final onesHigh = 9 - tens;
  return tens * 10 + rng.nextInt(onesHigh + 1);
}

Problem _complement(Random rng, bool standard) {
  const pairs = [
    [1, 9],
    [2, 8],
    [3, 7],
    [4, 6],
    [5, 5],
    [6, 4],
    [7, 3],
    [8, 2],
    [9, 1],
  ];
  final tens = standard ? 1 + rng.nextInt(9) : 1 + rng.nextInt(3);
  final pair = pairs[rng.nextInt(pairs.length)];
  return complements(tens, pair[0], pair[1]);
}

int _dollars(Random rng, bool standard, {required int rate}) {
  if (!standard && rate == 10) return rng.nextBool() ? 100 : 200;
  if (!standard && rate == 1) return 100 * (1 + rng.nextInt(2));
  if (!standard && rate == 5) return 20 * (1 + rng.nextInt(5));
  return 10 * (1 + rng.nextInt(20));
}

/// The question a child sees. Extra spaces do not make a second question.
String shownQuestion(Problem problem) =>
    problem.prompt.replaceAll(RegExp(r'\s+'), ' ').trim();

final _plainDivision = RegExp(r'^(\d+(?:\.\d+)?)\s*÷\s*(\d+(?:\.\d+)?)$');

/// True when a division asks for a number divided by itself, such as 12 ÷ 12.
bool dividendMatchesDivisor(String prompt) {
  final match = _plainDivision.firstMatch(prompt.trim());
  if (match == null) return false;
  return match.group(1) == match.group(2);
}

/// Questions already used in one practice round.
class RoundQuestions {
  final Set<String> prompts = {};
  var equalDivision = false;

  /// Keeps the question when it is new. A second n ÷ n is refused.
  bool take(Problem problem) {
    final question = shownQuestion(problem);
    if (!prompts.add(question)) return false;
    if (!dividendMatchesDivisor(question)) return true;
    if (equalDivision) {
      prompts.remove(question);
      return false;
    }
    equalDivision = true;
    return true;
  }
}

/// Draws until the question is new in this round. Returns null when the
/// pool has no unused question left.
Problem? drawUnique(RoundQuestions seen, Problem Function() build) {
  for (var i = 0; i < 80; i++) {
    final problem = build();
    if (seen.take(problem)) return problem;
  }
  return null;
}

List<Problem> _uniqueRound(List<Problem Function()> slots) {
  final seen = RoundQuestions();
  final items = <Problem>[];
  for (final slot in slots) {
    final problem = drawUnique(seen, slot);
    if (problem != null) items.add(problem);
  }
  return items;
}

List<Problem> buildLearnRound({
  required String trickId,
  required bool standard,
  required List<Problem> reviews,
  required Random rng,
}) {
  final seen = RoundQuestions();
  final reviewItems = <Problem>[];
  for (final review in reviews) {
    if (reviewItems.length == 5) break;
    if (seen.take(review)) reviewItems.add(review);
  }
  final fresh = <Problem>[];
  var guard = 0;
  while (fresh.length < 10 && guard < 120) {
    guard += 1;
    final guided = fresh.length < 3;
    final problem = generateTrick(
      trickId,
      standard: standard,
      rng: rng,
      guided: guided,
    );
    if (seen.take(problem)) fresh.add(problem);
  }
  return [...reviewItems, ...fresh];
}

Problem speedAdd(int a, int b) => Problem(
  trickId: 'speed:addition',
  prompt: '$a + $b',
  finalAnswer: '${a + b}',
  steps: [StepAsk(1, 'What is $a + $b?', '${a + b}')],
);

Problem speedSub(int a, int b) => Problem(
  trickId: 'speed:subtraction',
  prompt: '$a − $b',
  finalAnswer: '${a - b}',
  steps: [StepAsk(1, 'What is $a − $b?', '${a - b}')],
);

Problem speedMul(int a, int b) => Problem(
  trickId: 'speed:multiplication',
  prompt: '$a × $b',
  finalAnswer: '${a * b}',
  steps: [StepAsk(1, 'What is $a × $b?', '${a * b}')],
);

Problem speedDiv(int a, int b) {
  final answer = formatNum(a / b);
  return Problem(
    trickId: 'speed:division',
    prompt: '$a ÷ $b',
    finalAnswer: answer,
    steps: [StepAsk(1, 'What is $a ÷ $b?', answer)],
  );
}

String pickSpeedOperation(String selected, String grade, Random rng) {
  if (selected != 'mixed') return selected;
  switch (canonicalGrade(grade)) {
    case '5':
      const choices = ['percent', 'decimal', 'fraction'];
      return choices[rng.nextInt(choices.length)];
    case '3':
    case '4':
      return rng.nextBool() ? 'multiplication' : 'division';
    default:
      return rng.nextBool() ? 'addition' : 'subtraction';
  }
}

int _rollDigits(
  Random rng,
  int digits, {
  int minValue = 0,
  int maxValue = 9999,
}) {
  final lower = digits <= 1 ? 0 : pow(10, digits - 1).toInt();
  final upper = pow(10, digits).toInt() - 1;
  var start = max(lower, minValue);
  var end = min(upper, maxValue);
  if (end < start) {
    start = minValue;
    end = max(minValue, maxValue);
  }
  if (end == start) return start;
  return start + rng.nextInt(end - start + 1);
}

/// True when the round should follow the digit steppers instead of the
/// grade's built-in range. Defaults stay on that range: grade 1 is still
/// within 20, grade 2 still within 100.
bool _usesCustomDigits(SpeedConfig config, String grade) {
  final base = speedDefault(grade);
  final lo = min(config.digitMin, config.digitMax);
  final hi = max(config.digitMin, config.digitMax);
  return lo != base.digitMin || hi != base.digitMax;
}

int _rollDigitSpan(Random rng, SpeedConfig config, {int minValue = 0}) {
  final lo = min(config.digitMin, config.digitMax).clamp(1, 4).toInt();
  final hi = max(config.digitMin, config.digitMax).clamp(1, 4).toInt();
  final digits = lo + (hi == lo ? 0 : rng.nextInt(hi - lo + 1));
  final floor = digits <= 1
      ? minValue
      : max(minValue, pow(10, digits - 1).toInt());
  return _rollDigits(rng, digits, minValue: floor);
}

Problem _speedAddFromDigits(SpeedConfig config, Random rng) {
  return speedAdd(_rollDigitSpan(rng, config), _rollDigitSpan(rng, config));
}

Problem _speedSubFromDigits(SpeedConfig config, Random rng) {
  final a = _rollDigitSpan(rng, config);
  final b = _rollDigitSpan(rng, config);
  return speedSub(max(a, b), min(a, b));
}

Problem _speedMulFromDigits(SpeedConfig config, Random rng) {
  return speedMul(_rollDigitSpan(rng, config), _rollDigitSpan(rng, config));
}

Problem _speedDivFromDigits(SpeedConfig config, Random rng) {
  final lo = min(config.digitMin, config.digitMax).clamp(1, 4).toInt();
  final hi = max(config.digitMin, config.digitMax).clamp(1, 4).toInt();
  final digits = lo + (hi == lo ? 0 : rng.nextInt(hi - lo + 1));
  final divisor = _rollDigits(
    rng,
    digits,
    minValue: digits <= 1 ? 1 : pow(10, digits - 1).toInt(),
  );
  final maxProduct = pow(10, hi).toInt() - 1;
  final minProduct = lo <= 1 ? divisor : pow(10, lo - 1).toInt();
  var maxQuotient = max(1, maxProduct ~/ divisor);
  // Quotient 1 makes the dividend equal the divisor. Prefer a real split.
  var minQuotient = max(2, (minProduct + divisor - 1) ~/ divisor);
  if (minQuotient > maxQuotient) {
    minQuotient = maxQuotient;
  }
  final quotient = minQuotient + rng.nextInt(maxQuotient - minQuotient + 1);
  return speedDiv(divisor * quotient, divisor);
}

Problem nextDigitProblem(
  SpeedConfig config,
  String grade,
  Random rng, {
  int level = 0,
  Set<String>? used,
  String? operation,
}) {
  final op = operation ?? pickSpeedOperation(config.operation, grade, rng);
  const arithmetic = {'addition', 'subtraction', 'multiplication', 'division'};
  if (!arithmetic.contains(op)) return speedAdd(10, 10);
  final digits = max(config.digitMin, config.digitMax).clamp(2, 4);
  final rolled = rollDigitOperands(
    operation: op,
    digits: digits,
    level: level.clamp(0, 3),
    rng: rng,
    used: used ?? <String>{},
  );
  if (rolled == null) return speedAdd(tenPow(digits - 1), 10);
  return switch (rolled.operation) {
    'subtraction' => speedSub(rolled.a, rolled.b),
    'multiplication' => speedMul(rolled.a, rolled.b),
    'division' => speedDiv(rolled.a, rolled.b),
    _ => speedAdd(rolled.a, rolled.b),
  };
}

Problem nextSpeedProblem(
  SpeedConfig config,
  String grade,
  Random rng, {
  int level = 0,
  Set<String>? used,
}) {
  if (digitDrillApplies(config, grade)) {
    return nextDigitProblem(
      config,
      grade,
      rng,
      level: level,
      used: used,
    );
  }
  final operation = pickSpeedOperation(config.operation, grade, rng);
  switch (operation) {
    case 'subtraction':
      return _speedSub(config, grade, rng);
    case 'multiplication':
      return _speedMul(config, grade, rng);
    case 'division':
      return _speedDiv(config, grade, rng);
    case 'percent':
      final rate = [10, 5, 1][rng.nextInt(3)];
      final dollars = 10 * (1 + rng.nextInt(20));
      return percentOf(rate, dollars).copyWith(trickId: 'speed:percent');
    case 'decimal':
      return _speedDecimal(rng);
    case 'fraction':
      return _speedFraction(rng);
    default:
      return _speedAdd(config, grade, rng);
  }
}

Problem _speedDecimal(Random rng) {
  final kind = rng.nextInt(3);
  if (kind == 2) {
    final tenths = 1 + rng.nextInt(9);
    final whole = 1 + rng.nextInt(9);
    final answer = formatNum(tenths * whole / 10);
    final left = formatNum(tenths / 10);
    return Problem(
      trickId: 'speed:decimal',
      prompt: '$left × $whole',
      finalAnswer: answer,
      steps: [StepAsk(1, 'What is $left × $whole?', answer)],
    );
  }
  final a = 1 + rng.nextInt(50);
  final b = 1 + rng.nextInt(50);
  if (kind == 1) {
    final left = max(a, b);
    final right = min(a, b);
    final answer = formatNum((left - right) / 10);
    final shownLeft = formatNum(left / 10);
    final shownRight = formatNum(right / 10);
    return Problem(
      trickId: 'speed:decimal',
      prompt: '$shownLeft − $shownRight',
      finalAnswer: answer,
      steps: [StepAsk(1, 'What is $shownLeft − $shownRight?', answer)],
    );
  }
  final answer = formatNum((a + b) / 10);
  final shownLeft = formatNum(a / 10);
  final shownRight = formatNum(b / 10);
  return Problem(
    trickId: 'speed:decimal',
    prompt: '$shownLeft + $shownRight',
    finalAnswer: answer,
    steps: [StepAsk(1, 'What is $shownLeft + $shownRight?', answer)],
  );
}

Problem _speedFraction(Random rng) {
  const denominators = [2, 5, 10];
  final denominator = denominators[rng.nextInt(denominators.length)];
  var left = 1 + rng.nextInt(denominator);
  var right = 1 + rng.nextInt(denominator);
  final subtract = rng.nextBool() && left != right;
  if (subtract && right > left) {
    final swap = left;
    left = right;
    right = swap;
  }
  final numer = subtract ? left - right : left + right;
  final answer = numer % denominator == 0
      ? '${numer ~/ denominator}'
      : '$numer,$denominator';
  final sign = subtract ? '−' : '+';
  final prompt = '$left/$denominator $sign $right/$denominator';
  return Problem(
    trickId: 'speed:fraction',
    prompt: prompt,
    finalAnswer: answer,
    steps: [StepAsk(1, 'What is $prompt?', answer)],
  );
}

Problem _speedAdd(SpeedConfig config, String grade, Random rng) {
  if (_usesCustomDigits(config, grade)) {
    return _speedAddFromDigits(config, rng);
  }
  switch (canonicalGrade(grade)) {
    case 'K':
      final a = rng.nextInt(11);
      return speedAdd(a, rng.nextInt(11 - a));
    case '1':
      final a = _rollDigits(rng, config.digitMax, minValue: 0, maxValue: 20);
      final room = 20 - a;
      final b = room == 0 ? 0 : rng.nextInt(room + 1);
      return speedAdd(a, b);
    case '2':
    case '3':
    case '4':
      final a = _rollDigits(rng, 2, minValue: 10, maxValue: 90);
      final room = 100 - a;
      var b = rng.nextInt(room + 1);
      if (b < 10 && room >= 10) b = 10 + rng.nextInt(room - 9);
      return speedAdd(a, b);
    default:
      final a = _rollDigits(rng, config.digitMin);
      final b = _rollDigits(rng, config.digitMax);
      return speedAdd(a, b);
  }
}

Problem _speedSub(SpeedConfig config, String grade, Random rng) {
  if (_usesCustomDigits(config, grade)) {
    return _speedSubFromDigits(config, rng);
  }
  switch (canonicalGrade(grade)) {
    case 'K':
      final a = rng.nextInt(11);
      return speedSub(a, rng.nextInt(a + 1));
    case '1':
      final a = _rollDigits(rng, config.digitMax, maxValue: 20);
      return speedSub(a, rng.nextInt(a + 1));
    case '2':
    case '3':
    case '4':
      final a = _rollDigits(rng, 2, minValue: 20, maxValue: 99);
      var b = _rollDigits(rng, 2, minValue: 10, maxValue: a);
      if (b > a) b = a;
      return speedSub(a, b);
    default:
      final a = _rollDigits(rng, config.digitMax, minValue: 1);
      final b = _rollDigits(rng, config.digitMin, maxValue: a);
      return speedSub(max(a, b), min(a, b));
  }
}

Problem _speedMul(SpeedConfig config, String grade, Random rng) {
  if (_usesCustomDigits(config, grade)) {
    return _speedMulFromDigits(config, rng);
  }
  if (canonicalGrade(grade) == '4' || config.digitMax >= 2) {
    final a = 10 + rng.nextInt(90);
    final b = 2 + rng.nextInt(8);
    return speedMul(a, b);
  }
  final a = rng.nextInt(11);
  final b = rng.nextInt(5) == 0 ? 5 : rng.nextInt(11);
  return speedMul(a, b);
}

Problem _speedDiv(SpeedConfig config, String grade, Random rng) {
  if (_usesCustomDigits(config, grade)) {
    return _speedDivFromDigits(config, rng);
  }
  if (canonicalGrade(grade) == '4' || config.digitMax >= 2) {
    for (var attempt = 0; attempt < 24; attempt++) {
      final divisor = 2 + rng.nextInt(8);
      final quotient = 2 + rng.nextInt(10);
      final dividend = divisor * quotient;
      if (dividend <= 99) return speedDiv(dividend, divisor);
    }
  }
  final divisor = 1 + rng.nextInt(10);
  // Quotient 0 or 1 makes 0 ÷ n or n ÷ n. Keep those out of a speed round.
  final quotient = 2 + rng.nextInt(9);
  return speedDiv(divisor * quotient, divisor);
}

List<Problem> buildSpeedQueue(
  SpeedConfig config,
  String grade,
  Random rng, {
  int level = 0,
}) {
  final count = config.limitMode == 'count' ? config.limitValue : 40;
  if (!digitDrillApplies(config, grade)) {
    return _uniqueRound([
      for (var i = 0; i < count; i++)
        () => nextSpeedProblem(config, grade, rng, level: level),
    ]);
  }
  final used = <String>{};
  final seen = RoundQuestions();
  final items = <Problem>[];
  var guard = 0;
  while (items.length < count && guard < count + 40) {
    guard += 1;
    final before = used.length;
    final problem = nextDigitProblem(
      config,
      grade,
      rng,
      level: level,
      used: used,
    );
    if (used.length == before) break;
    if (seen.take(problem)) items.add(problem);
  }
  if (count > 0 && items.length * 10 < count * 8) {
    developer.log(
      'digit drill shortfall: requested $count, actual ${items.length}. '
      '可提高题量或调大位数模式',
    );
  }
  return items;
}

/// What a speed round actually asks, for this grade and these settings.
String speedPracticeDetail(
  SpeedConfig config,
  String grade, {
  String language = 'zh',
}) {
  final zh = language != 'en';
  final id = canonicalGrade(grade);
  final drilled = _digitModeDetail(config, grade, zh);
  if (drilled != null) return drilled;
  final digits = _customDigitPhrase(config, grade, zh);
  if (digits != null &&
      const {
        'mixed',
        'addition',
        'subtraction',
        'multiplication',
        'division',
      }.contains(config.operation)) {
    return _customDigitDetail(config, id, digits, zh);
  }
  switch (config.operation) {
    case 'mixed':
      return switch (id) {
        'K' => zh ? '10 以内的加法和减法' : 'Addition and subtraction within 10',
        '1' => _speedBound(config, zh, both: true),
        '2' =>
          zh
              ? '100 以内的两位数加法和减法'
              : 'Two-digit addition and subtraction within 100',
        '3' || '4' => _speedTimes(config, id, zh, both: true),
        _ =>
          zh
              ? '10%、5%、1%，一位小数，分母是 2、5、10 的分数'
              : '10%, 5%, and 1%, tenths, and fractions with denominator 2, 5, or 10',
      };
    case 'addition':
      return _speedAddDetail(config, id, zh);
    case 'subtraction':
      return _speedSubDetail(config, id, zh);
    case 'multiplication':
      return _speedTimes(config, id, zh, both: false);
    case 'division':
      return _speedDivide(config, id, zh);
    case 'percent':
      return zh ? '价格的 10%、5% 和 1%' : '10%, 5%, and 1% of a price';
    case 'decimal':
      return zh
          ? '一位小数的加法、减法和乘法'
          : 'Adding, subtracting, and multiplying tenths';
    case 'fraction':
      return zh
          ? '分母是 2、5、10 的分数加减'
          : 'Adding and subtracting fractions with denominator 2, 5, or 10';
    default:
      return operationLabel(config.operation, language: language);
  }
}

/// Three sample prompts from the same generator the round will use.
List<String> speedExamplePrompts(SpeedConfig config, String grade) {
  final rng = Random(
    Object.hash(
      canonicalGrade(grade),
      config.operation,
      config.digitMin,
      config.digitMax,
    ),
  );
  final prompts = <String>[];
  var guard = 0;
  while (prompts.length < 3 && guard < 24) {
    guard += 1;
    final prompt = nextSpeedProblem(config, grade, rng).prompt;
    if (!prompts.contains(prompt)) prompts.add(prompt);
  }
  return prompts;
}

String? _digitModeDetail(SpeedConfig config, String grade, bool zh) {
  if (!digitDrillApplies(config, grade) || _usesCustomDigits(config, grade)) {
    return null;
  }
  final digits = max(config.digitMin, config.digitMax);
  final name = zh ? '$digits 位数' : '$digits-digit';
  return switch (config.operation) {
    'addition' => zh ? '$name加法' : '$name addition',
    'subtraction' => zh ? '$name减法' : '$name subtraction',
    'multiplication' => zh ? '$name乘法' : '$name multiplication',
    'division' => zh ? '$name除法' : '$name division',
    _ => switch (canonicalGrade(grade)) {
      '3' || '4' => zh ? '$name乘法和除法' : '$name multiplication and division',
      _ => zh ? '$name加法和减法' : '$name addition and subtraction',
    },
  };
}

String? _customDigitPhrase(SpeedConfig config, String grade, bool zh) {
  if (!_usesCustomDigits(config, grade)) return null;
  final lo = min(config.digitMin, config.digitMax).clamp(1, 4).toInt();
  final hi = max(config.digitMin, config.digitMax).clamp(1, 4).toInt();
  if (lo == hi) return zh ? '$lo 位数' : '$lo digits';
  return zh ? '$lo 到 $hi 位' : '$lo to $hi digits';
}

String _customDigitDetail(
  SpeedConfig config,
  String grade,
  String phrase,
  bool zh,
) {
  final operation = switch (config.operation) {
    'addition' => zh ? '加法' : 'Addition',
    'subtraction' => zh ? '减法' : 'Subtraction',
    'multiplication' => zh ? '乘法' : 'Multiplication',
    'division' => zh ? '除法' : 'Division',
    _ => switch (grade) {
      '3' || '4' => zh ? '加减乘除' : 'The four operations',
      _ => zh ? '加法和减法' : 'Addition and subtraction',
    },
  };
  return zh ? '$phrase的$operation' : '$operation with $phrase';
}

String _speedBound(SpeedConfig config, bool zh, {required bool both}) {
  if (config.digitMax <= 1) {
    if (both) {
      return zh
          ? '一位数加法和减法，结果不超过 20'
          : 'One-digit addition and subtraction, results up to 20';
    }
    return zh ? '一位数加法，结果不超过 20' : 'One-digit addition, results up to 20';
  }
  if (both) {
    return zh ? '20 以内的加法和减法' : 'Addition and subtraction within 20';
  }
  return zh ? '20 以内的加法' : 'Addition within 20';
}

String _speedAddDetail(SpeedConfig config, String grade, bool zh) {
  return switch (grade) {
    'K' => zh ? '10 以内的加法' : 'Addition within 10',
    '1' => _speedBound(config, zh, both: false),
    '2' || '3' || '4' => zh ? '100 以内的两位数加法' : 'Two-digit addition within 100',
    _ =>
      zh
          ? '${config.digitMin} 到 ${config.digitMax} 位的加法'
          : 'Addition with ${config.digitMin} to ${config.digitMax} digits',
  };
}

String _speedSubDetail(SpeedConfig config, String grade, bool zh) {
  if (grade == '1' && config.digitMax <= 1) {
    return zh ? '一位数减法，差不超过 20' : 'One-digit subtraction, differences up to 20';
  }
  return switch (grade) {
    'K' => zh ? '10 以内的减法' : 'Subtraction within 10',
    '1' => zh ? '20 以内的减法' : 'Subtraction within 20',
    '2' ||
    '3' ||
    '4' => zh ? '100 以内的两位数减法' : 'Two-digit subtraction within 100',
    _ =>
      zh
          ? '${config.digitMin} 到 ${config.digitMax} 位的减法'
          : 'Subtraction with ${config.digitMin} to ${config.digitMax} digits',
  };
}

bool _speedWideFactors(SpeedConfig config, String grade) {
  return grade == '4' || config.digitMax >= 2;
}

String _speedTimes(
  SpeedConfig config,
  String grade,
  bool zh, {
  required bool both,
}) {
  if (_speedWideFactors(config, grade)) {
    return both
        ? (zh
              ? '两位数乘一位数，以及两位数以内的除法'
              : 'Two-digit times one-digit, and division within two digits')
        : (zh ? '两位数乘一位数' : 'Two-digit times one-digit');
  }
  return both
      ? (zh ? '100 以内的乘法口诀和除法' : 'Multiplication and division facts within 100')
      : (zh ? '100 以内的乘法口诀' : 'Multiplication facts within 100');
}

String _speedDivide(SpeedConfig config, String grade, bool zh) {
  if (_speedWideFactors(config, grade)) {
    return zh ? '两位数以内的除法' : 'Division within two digits';
  }
  return zh ? '100 以内的除法口诀' : 'Division facts within 100';
}

/// Twenty kindergarten problems: fluency within 5, counting within 10,
/// one more and one less, and the pairs that make 5 and 10.
List<Problem> buildKindergartenDaily(Random rng) {
  final items = _uniqueRound([
    for (var i = 0; i < 4; i++) () => _withinFiveAdd(rng),
    for (var i = 0; i < 4; i++) () => _withinFiveSub(rng),
    for (var i = 0; i < 3; i++) () => _withinTenAdd(rng),
    for (var i = 0; i < 3; i++) () => _withinTenSub(rng),
    for (var i = 0; i < 2; i++) () => oneMore(rng.nextInt(10)),
    () => oneLess(1 + rng.nextInt(10)),
    () => pairsToFive(rng.nextInt(6)),
    () => pairsToFive(rng.nextInt(6)),
    () => pairsToTen(rng.nextInt(10)),
  ]);
  items.shuffle(rng);
  return items;
}

Problem _withinFiveAdd(Random rng) {
  final a = rng.nextInt(6);
  final b = rng.nextInt(6 - a);
  return speedAdd(a, b);
}

Problem _withinFiveSub(Random rng) {
  final a = rng.nextInt(6);
  final b = rng.nextInt(a + 1);
  return speedSub(a, b);
}

Problem _withinTenAdd(Random rng) {
  final sum = 6 + rng.nextInt(5);
  final a = 1 + rng.nextInt(sum - 1);
  return speedAdd(a, sum - a);
}

Problem _withinTenSub(Random rng) {
  final a = 6 + rng.nextInt(5);
  final b = 1 + rng.nextInt(a);
  return speedSub(a, b);
}

/// Twenty first-grade problems: facts within 10 and 20, doubles, bonds to 20,
/// ten more and ten less, and adding tens.
List<Problem> buildGradeOneDaily(Random rng) {
  final items = _uniqueRound([
    for (var i = 0; i < 2; i++) () => _fluencyTenAdd(rng),
    for (var i = 0; i < 2; i++) () => _fluencyTenSub(rng),
    for (var i = 0; i < 4; i++) () => _crossTenAdd(rng),
    for (var i = 0; i < 3; i++) () => _withinTwentySub(rng),
    for (var i = 0; i < 2; i++) () => gradeOneDoubles(6 + rng.nextInt(5)),
    for (var i = 0; i < 2; i++) () => nearDoubles(5 + rng.nextInt(5)),
    for (var i = 0; i < 2; i++) () => pairsToTwenty(rng.nextInt(21)),
    () => tenMore(10 + rng.nextInt(81)),
    () => tenLess(10 + rng.nextInt(90)),
    () {
      final tens = 1 + rng.nextInt(8);
      return addTens(tens, 1 + rng.nextInt(9 - tens));
    },
  ]);
  items.shuffle(rng);
  return items;
}

Problem _fluencyTenAdd(Random rng) {
  final left = rng.nextInt(11);
  return speedAdd(left, rng.nextInt(11 - left));
}

Problem _fluencyTenSub(Random rng) {
  final left = rng.nextInt(11);
  return speedSub(left, rng.nextInt(left + 1));
}

Problem _crossTenAdd(Random rng) {
  var left = 2 + rng.nextInt(8);
  var low = 11 - left;
  if (low > 9) {
    left = 8;
    low = 3;
  }
  final right = low + rng.nextInt(10 - low);
  return speedAdd(left, right);
}

Problem _withinTwentySub(Random rng) {
  final total = 11 + rng.nextInt(8);
  final high = min(9, total - 1);
  final part = 2 + rng.nextInt(high - 1);
  return speedSub(total, part);
}

/// Twenty second-grade problems: facts within 20, two-digit place value,
/// a pair to 100, 100 more and 100 less, and the 2, 5, and 10 tables.
List<Problem> buildGradeTwoDaily(Random rng) {
  final items = _uniqueRound([
    for (var i = 0; i < 2; i++) () => _gradeTwoWithin20Add(rng),
    for (var i = 0; i < 2; i++) () => _gradeTwoWithin20Sub(rng),
    for (var i = 0; i < 3; i++) () => _gradeTwoAddOnes(rng),
    for (var i = 0; i < 2; i++) () => _gradeTwoAddTens(rng),
    for (var i = 0; i < 2; i++) () => _gradeTwoSubTens(rng),
    for (var i = 0; i < 2; i++) () => _gradeTwoSubOnes(rng),
    () => _gradeTwoSum(rng),
    () => pairsToHundred(rng.nextInt(11)),
    () => hundredMore(100 + rng.nextInt(801)),
    () => hundredLess(100 + rng.nextInt(900)),
    () => timesTwo(1 + rng.nextInt(10)),
    () => timesFiveTable(1 + rng.nextInt(10)),
    () => timesTenTable(1 + rng.nextInt(10)),
  ]);
  items.shuffle(rng);
  return items;
}

/// Twenty third-grade problems: 3, 4, 6, 7, and 8 facts, a one-digit
/// number times tens, hundreds added or taken away, and rounding.
List<Problem> buildGradeThreeDaily(Random rng) {
  final items = _uniqueRound([
    for (var i = 0; i < 4; i++) () => _gradeThreeFact(rng),
    for (var i = 0; i < 4; i++) () => _gradeThreeQuotient(rng),
    for (var i = 0; i < 2; i++)
      () => timesTens(2 + rng.nextInt(8), 2 + rng.nextInt(8)),
    for (var i = 0; i < 2; i++) () => _plusHundreds(rng, true),
    for (var i = 0; i < 2; i++) () => _minusHundreds(rng, true),
    for (var i = 0; i < 2; i++) () => _gradeThreeAddOnes(rng),
    for (var i = 0; i < 2; i++) () => _roundTen(rng, true),
    () => _roundHundred(rng, true),
    () => _gradeThreeSubTens(rng),
  ]);
  items.shuffle(rng);
  return items;
}

const _gradeThreeFactors = [3, 4, 6, 7, 8, 9];

Problem _gradeThreeFact(Random rng) {
  final factor = _gradeThreeFactors[rng.nextInt(_gradeThreeFactors.length)];
  return speedMul(factor, 2 + rng.nextInt(8));
}

Problem _gradeThreeQuotient(Random rng) {
  const divisors = [3, 4, 6, 7, 8];
  final divisor = divisors[rng.nextInt(divisors.length)];
  final quotient = 2 + rng.nextInt(8);
  return speedDiv(divisor * quotient, divisor);
}

Problem _gradeThreeAddOnes(Random rng) {
  final hundreds = 1 + rng.nextInt(8);
  final digit = 1 + rng.nextInt(8);
  final n = hundreds * 100 + rng.nextInt(10) * 10 + digit;
  final need = 10 - digit;
  return speedAdd(n, need + rng.nextInt(10 - need));
}

Problem _gradeThreeSubTens(Random rng) {
  final n = 120 + rng.nextInt(780);
  final tensDigit = (n ~/ 10) % 10;
  final take = tensDigit == 0 ? 10 : (1 + rng.nextInt(tensDigit)) * 10;
  return speedSub(n, take);
}

Problem _plusHundreds(Random rng, bool standard) {
  final have = standard ? 1 + rng.nextInt(6) : 1 + rng.nextInt(3);
  final n = have * 100 + rng.nextInt(100);
  final room = 9 - have;
  final hundreds = 1 + rng.nextInt(standard ? room : min(room, 2));
  return plusHundreds(n, hundreds);
}

Problem _minusHundreds(Random rng, bool standard) {
  final have = standard ? 2 + rng.nextInt(8) : 2 + rng.nextInt(3);
  final n = have * 100 + rng.nextInt(100);
  final hundreds = 1 + rng.nextInt(standard ? have : min(have, 2));
  return minusHundreds(n, hundreds);
}

Problem _plusOnes(Random rng, bool standard) {
  final hundreds = standard ? 1 + rng.nextInt(8) : 1 + rng.nextInt(3);
  final digit = standard ? 1 + rng.nextInt(8) : 5 + rng.nextInt(4);
  final n = hundreds * 100 + rng.nextInt(10) * 10 + digit;
  final need = 10 - digit;
  return plusOnes(n, need + rng.nextInt(10 - need));
}

Problem _roundTen(Random rng, bool standard) {
  var n = 21 + rng.nextInt(standard ? 70 : 30);
  if (n % 10 == 0) n += 3;
  return roundToTen(n);
}

Problem _roundHundred(Random rng, bool standard) {
  var n = 110 + rng.nextInt(standard ? 700 : 190);
  if (n % 100 == 0) n += 20;
  return roundToHundred(n);
}

/// Twenty fourth-grade problems: the 12 table, two-digit and three-digit
/// products, place value by 10 and 100, and thousands.
List<Problem> buildGradeFourDaily(Random rng) {
  final items = _uniqueRound([
    for (var i = 0; i < 2; i++) () => _gradeFourFact(rng),
    for (var i = 0; i < 3; i++) () => _gradeFourQuotient(rng),
    for (var i = 0; i < 2; i++) () => _gradeFourSplit(rng),
    for (var i = 0; i < 2; i++) () => _gradeFourThree(rng),
    for (var i = 0; i < 2; i++) () => _gradeFourPair(rng),
    () => timesNine(2 + rng.nextInt(11)),
    () => timesTwelve(2 + rng.nextInt(11)),
    () => timesHundred(12 + rng.nextInt(69)),
    () => _divideByTen(rng, true),
    () => divideByHundred(4 + rng.nextInt(93)),
    () => _plusThousands(rng, true),
    () => _minusThousands(rng, true),
    () => _roundThousand(rng, true),
    () => _threeFactors(rng, true),
  ]);
  items.shuffle(rng);
  return items;
}

Problem _gradeFourFact(Random rng) {
  return speedMul(12 + rng.nextInt(88), 2 + rng.nextInt(8));
}

Problem _gradeFourQuotient(Random rng) {
  final divisor = 2 + rng.nextInt(11);
  final quotient = 2 + rng.nextInt(11);
  return speedDiv(divisor * quotient, divisor);
}

Problem _gradeFourSplit(Random rng) {
  final n = (2 + rng.nextInt(8)) * 10 + (1 + rng.nextInt(9));
  return byDigit(n, 2 + rng.nextInt(8));
}

Problem _gradeFourThree(Random rng) {
  final n =
      (1 + rng.nextInt(4)) * 100 +
      (1 + rng.nextInt(5)) * 10 +
      (1 + rng.nextInt(5));
  return threeByDigit(n, 2 + rng.nextInt(3));
}

Problem _gradeFourPair(Random rng) {
  return twoByTwo(12 + rng.nextInt(19), 12 + rng.nextInt(4));
}

Problem _byDigit(Random rng, bool standard) {
  final tens = standard ? 2 + rng.nextInt(8) : 2 + rng.nextInt(3);
  final ones = 1 + rng.nextInt(9);
  final factor = standard ? 2 + rng.nextInt(8) : 2 + rng.nextInt(3);
  return byDigit(tens * 10 + ones, factor);
}

Problem _threeByDigit(Random rng, bool standard) {
  final hundreds = standard ? 1 + rng.nextInt(6) : 1 + rng.nextInt(3);
  final tens = 1 + rng.nextInt(9);
  final ones = 1 + rng.nextInt(9);
  final factor = standard ? 2 + rng.nextInt(5) : 2 + rng.nextInt(2);
  return threeByDigit(hundreds * 100 + tens * 10 + ones, factor);
}

Problem _twoByTwo(Random rng, bool standard) {
  final a = standard ? 12 + rng.nextInt(39) : 12 + rng.nextInt(9);
  final b = standard ? 12 + rng.nextInt(8) : 12 + rng.nextInt(3);
  return twoByTwo(a, b);
}

Problem _threeFactors(Random rng, bool standard) {
  final a = standard ? 2 + rng.nextInt(8) : 2 + rng.nextInt(4);
  final b = standard ? 2 + rng.nextInt(8) : 5;
  final c = standard ? 2 + rng.nextInt(8) : 2 + rng.nextInt(4);
  return threeFactors(a, b, c);
}

Problem _divideByTen(Random rng, bool standard) {
  var n = (standard ? 11 : 11) + rng.nextInt(standard ? 89 : 40);
  if (n % 10 == 0) n += 3;
  if (n > 99) n = 97;
  return divideByTen(n);
}

Problem _divideChunks(Random rng, bool standard) {
  final divisor = standard ? 2 + rng.nextInt(3) : 2 + rng.nextInt(2);
  final tensChoices = [for (var t = divisor; t <= 9; t += divisor) t];
  final onesChoices = [for (var o = 0; o <= 9; o += divisor) o];
  final tens = tensChoices[rng.nextInt(tensChoices.length)];
  final ones = onesChoices[rng.nextInt(onesChoices.length)];
  return divideChunks(tens * 10 + ones, divisor);
}

Problem _plusThousands(Random rng, bool standard) {
  final have = standard ? 1 + rng.nextInt(6) : 1 + rng.nextInt(3);
  final n = have * 1000 + rng.nextInt(1000);
  final room = 9 - have;
  final thousands = 1 + rng.nextInt(standard ? room : min(room, 2));
  return plusThousands(n, thousands);
}

Problem _minusThousands(Random rng, bool standard) {
  final have = standard ? 2 + rng.nextInt(8) : 2 + rng.nextInt(3);
  final n = have * 1000 + rng.nextInt(1000);
  final thousands = 1 + rng.nextInt(standard ? have : min(have, 2));
  return minusThousands(n, thousands);
}

Problem _roundThousand(Random rng, bool standard) {
  var n = 1000 + rng.nextInt(standard ? 8000 : 3000);
  if (n % 1000 == 0) n += 460;
  if (n > 9999) n = 9460;
  return roundToThousand(n);
}

Problem _roundFourHundred(Random rng, bool standard) {
  var n = 1000 + rng.nextInt(standard ? 8000 : 2000);
  if (n % 100 == 0) n += 30;
  if (n > 9999) n = 9930;
  return roundFourToHundred(n);
}

/// Twenty fifth-grade problems: decimal place value, tenths, a fraction
/// of a quantity, the common percents, and a power of ten.
List<Problem> buildGradeFiveDaily(Random rng) {
  final items = _uniqueRound([
    for (var i = 0; i < 2; i++) () => _addTenths(rng, true),
    for (var i = 0; i < 2; i++) () => _subTenths(rng, true),
    for (var i = 0; i < 2; i++) () => _tenthsTimes(rng, true),
    () => _decimalShift(rng, true, times: true),
    () => _decimalShift(rng, true, times: true, hundred: true),
    () => _decimalShift(rng, true, times: false),
    () => divideByThousand((8 + rng.nextInt(30)) * 10),
    () => _half(rng, true),
    () => _fractionOf(rng, true),
    () => percent50(_percentAmount(rng, true)),
    () => percent25(_percentAmount(rng, true)),
    () => percentOf(10, _percentAmount(rng, true)),
    () => percent20(_percentAmount(rng, true)),
    () => _roundWhole(rng, true),
    () => _roundTenth(rng, true),
    () => cube(2 + rng.nextInt(9)),
    () => timesFifty(2 + rng.nextInt(19)),
  ]);
  items.shuffle(rng);
  return items;
}

Problem _decimalShift(
  Random rng,
  bool standard, {
  required bool times,
  bool hundred = false,
}) {
  var tenths = 11 + rng.nextInt(standard ? 89 : 39);
  if (tenths % 10 == 0) tenths += 3;
  if (times && hundred) return decimalTimesHundred(tenths);
  if (times) return decimalTimesTen(tenths);
  return decimalDivideTen(tenths);
}

Problem _addTenths(Random rng, bool standard) {
  final left = 1 + rng.nextInt(standard ? 80 : 30);
  final right = 1 + rng.nextInt(standard ? 50 : 20);
  return addTenths(left, right);
}

Problem _subTenths(Random rng, bool standard) {
  final bOnes = standard ? rng.nextInt(6) : rng.nextInt(3);
  final bTenths = 1 + rng.nextInt(9);
  final aTenths = rng.nextInt(bTenths);
  final aOnes = bOnes + 1 + rng.nextInt(standard ? 4 : 2);
  return subTenths(aOnes * 10 + aTenths, bOnes * 10 + bTenths);
}

Problem _tenthsTimes(Random rng, bool standard) {
  final tenths = standard ? 6 + rng.nextInt(30) : 5 + rng.nextInt(15);
  final factor = standard ? 2 + rng.nextInt(7) : 2 + rng.nextInt(3);
  return tenthsTimes(tenths, factor);
}

Problem _half(Random rng, bool standard) {
  final tens = standard ? 1 + rng.nextInt(7) : 1 + rng.nextInt(3);
  const ones = [2, 4, 6, 8];
  return halfOf(tens * 10 + ones[rng.nextInt(ones.length)]);
}

Problem _fractionOf(Random rng, bool standard) {
  final kind = rng.nextInt(4);
  final numerator = switch (kind) {
    0 => 3,
    1 => 2,
    2 => 4,
    _ => 3,
  };
  final denominator = kind == 0 ? 4 : 5;
  final groups = 2 + rng.nextInt(standard ? 8 : 3);
  return fractionOf(numerator, denominator, groups * denominator);
}

int _percentAmount(Random rng, bool standard) {
  return 20 * (1 + rng.nextInt(standard ? 10 : 4));
}

Problem _roundWhole(Random rng, bool standard) {
  var tenths = 11 + rng.nextInt(standard ? 80 : 30);
  if (tenths % 10 == 0) tenths += 4;
  return roundDecimal(tenths);
}

Problem _roundTenth(Random rng, bool standard) {
  var hundredths = 101 + rng.nextInt(standard ? 800 : 200);
  if (hundredths % 10 == 0) hundredths += 4;
  return roundToTenth(hundredths);
}

Problem _squareTeen(Random rng, bool standard) {
  var n = 11 + rng.nextInt(standard ? 9 : 4);
  if (n == 15) n = 16;
  return squareTeen(n);
}

Problem _gradeTwoWithin20Add(Random rng) {
  final left = rng.nextInt(21);
  return speedAdd(left, rng.nextInt(21 - left));
}

Problem _gradeTwoWithin20Sub(Random rng) {
  final left = rng.nextInt(21);
  return speedSub(left, rng.nextInt(left + 1));
}

Problem _gradeTwoAddOnes(Random rng) {
  final digit = 1 + rng.nextInt(8);
  final n = (1 + rng.nextInt(8)) * 10 + digit;
  final need = 10 - digit;
  return speedAdd(n, need + rng.nextInt(10 - need));
}

Problem _gradeTwoAddTens(Random rng) {
  final n = 10 + rng.nextInt(70);
  final room = 9 - n ~/ 10;
  return speedAdd(n, (1 + rng.nextInt(room)) * 10);
}

Problem _gradeTwoSubTens(Random rng) {
  final tens = 1 + rng.nextInt(9);
  final n = tens * 10 + rng.nextInt(10);
  return speedSub(n, (1 + rng.nextInt(tens)) * 10);
}

Problem _gradeTwoSubOnes(Random rng) {
  final digit = rng.nextInt(9);
  final n = (1 + rng.nextInt(8)) * 10 + digit;
  return speedSub(n, digit + 1 + rng.nextInt(9 - digit));
}

Problem _gradeTwoSum(Random rng) {
  return speedAdd(20 + rng.nextInt(30), 20 + rng.nextInt(30));
}

List<String> speechClips(String prompt) {
  final normalized = prompt
      .replaceAll('×', ' times ')
      .replaceAll('−', ' minus ')
      .replaceAll('÷', ' divided by ')
      .replaceAll('³', ' cubed ')
      .replaceAll('²', ' squared ')
      .replaceAll('%', ' percent ')
      .replaceAll('\$', ' dollars ')
      .replaceAll('?', ' what ')
      .replaceAll('=', ' equals ')
      .replaceAll('+', ' plus ');
  final clips = <String>[];
  final pattern = RegExp(r'\d+\.\d+|\d+|[A-Za-z]+');
  for (final match in pattern.allMatches(normalized)) {
    final token = match.group(0)!;
    if (RegExp(r'^\d').hasMatch(token)) {
      clips.addAll(_numberClips(token));
    } else {
      clips.add(token.toLowerCase());
    }
  }
  return clips;
}

List<String> _numberClips(String token) {
  if (token.contains('.')) {
    final parts = token.split('.');
    return [
      ..._integerClips(int.parse(parts[0])),
      'point',
      ...parts[1].split('').map((digit) => 'n$digit'),
    ];
  }
  return _integerClips(int.parse(token));
}

List<String> _integerClips(int value) {
  if (value < 0) return ['minus', ..._integerClips(-value)];
  if (value < 20) return ['n$value'];
  if (value < 100) {
    final tens = value ~/ 10 * 10;
    final ones = value % 10;
    return ones == 0 ? ['n$tens'] : ['n$tens', 'n$ones'];
  }
  if (value < 1000) {
    final hundreds = value ~/ 100;
    final rest = value % 100;
    return ['n$hundreds', 'hundred', if (rest != 0) ..._integerClips(rest)];
  }
  if (value < 10000) {
    final thousands = value ~/ 1000;
    final rest = value % 1000;
    return ['n$thousands', 'thousand', if (rest != 0) ..._integerClips(rest)];
  }
  return value.toString().split('').map((digit) => 'n$digit').toList();
}

/// Spoken form of a problem. `language` is `zh` or `en`.
String spokenPrompt(String prompt, {String language = 'zh'}) {
  final zh = language != 'en';
  final roundTo = RegExp(
    r'^round (\d+(?:\.\d+)?) to (1000|100|10|0\.1|1)$',
  ).firstMatch(prompt.trim());
  if (roundTo != null) {
    final number = roundTo.group(1)!;
    final place = roundTo.group(2)!;
    if (zh) {
      final placeName = switch (place) {
        '1' => '整数',
        '0.1' => '十分位',
        '10' => '整十',
        '100' => '整百',
        _ => '整千',
      };
      return '把${_spokenNumber(number, true)}四舍五入到$placeName';
    }
    final placeName = switch (place) {
      '1' => 'whole number',
      '0.1' => 'tenth',
      '10' => 'ten',
      '100' => 'hundred',
      _ => 'thousand',
    };
    return 'round ${_spokenNumber(number, false)} to the nearest $placeName';
  }
  final percentOf = RegExp(r'^(\d+)% of \$(\d+)$').firstMatch(prompt.trim());
  if (percentOf != null) {
    final percent = int.parse(percentOf.group(1)!);
    final dollars = int.parse(percentOf.group(2)!);
    return zh
        ? '${_zhInt(dollars)}美元的百分之${_zhInt(percent)}'
        : '${_enInt(percent)} percent of ${_enInt(dollars)} dollars';
  }
  final withPercent = prompt.replaceAllMapped(
    RegExp(r'(\d+(?:\.\d+)?)%'),
    (match) => zh
        ? '百分之${_spokenNumber(match.group(1)!, true)}'
        : '${_spokenNumber(match.group(1)!, false)} percent',
  );
  final withMoney = withPercent.replaceAllMapped(
    RegExp(r'\$(\d+(?:\.\d+)?)'),
    (match) => zh
        ? '${_spokenNumber(match.group(1)!, true)}美元'
        : '${_spokenNumber(match.group(1)!, false)} dollars',
  );
  final mapped = withMoney
      .replaceAll('×', zh ? ' 乘 ' : ' times ')
      .replaceAll('−', zh ? ' 减 ' : ' minus ')
      .replaceAll('–', zh ? ' 减 ' : ' minus ')
      .replaceAll('÷', zh ? ' 除以 ' : ' divided by ')
      .replaceAll('³', zh ? '的立方' : ' cubed')
      .replaceAll('²', zh ? '的平方' : ' squared')
      .replaceAllMapped(RegExp(r'(\d+)/(\d+)'), (match) {
        final numerator = int.parse(match.group(1)!);
        final denominator = int.parse(match.group(2)!);
        return zh
            ? '${_zhInt(denominator)}分之${_zhInt(numerator)}'
            : '${_enInt(numerator)} over ${_enInt(denominator)}';
      })
      .replaceAll('+', zh ? ' 加 ' : ' plus ')
      .replaceAll('=', zh ? ' 等于 ' : ' equals ')
      .replaceAll('?', zh ? '几' : ' what ');
  final spoken = mapped.replaceAllMapped(
    RegExp(r'\d+(?:\.\d+)?'),
    (match) => _spokenNumber(match.group(0)!, zh),
  );
  if (zh) return spoken.replaceAll(RegExp(r'\s+'), '');
  return spoken.replaceAll(RegExp(r'\s+'), ' ').trim();
}

String _spokenNumber(String token, bool zh) {
  if (!token.contains('.')) {
    return zh ? _zhInt(int.parse(token)) : _enInt(int.parse(token));
  }
  final parts = token.split('.');
  final whole = zh ? _zhInt(int.parse(parts[0])) : _enInt(int.parse(parts[0]));
  final fraction = parts[1]
      .split('')
      .map((digit) {
        final value = int.parse(digit);
        return zh ? _zhInt(value) : _enInt(value);
      })
      .join(zh ? '' : ' ');
  return zh ? '$whole点$fraction' : '$whole point $fraction';
}

String _zhInt(int value) {
  const digits = ['零', '一', '二', '三', '四', '五', '六', '七', '八', '九'];
  if (value < 0) return '负${_zhInt(-value)}';
  if (value < 10) return digits[value];
  if (value < 20) return value == 10 ? '十' : '十${digits[value % 10]}';
  if (value < 100) {
    final ones = value % 10;
    return '${digits[value ~/ 10]}十${ones == 0 ? '' : digits[ones]}';
  }
  if (value < 1000) {
    final rest = value % 100;
    final head = '${digits[value ~/ 100]}百';
    if (rest == 0) return head;
    if (rest < 10) return '$head零${digits[rest]}';
    return '$head${_zhInt(rest)}';
  }
  if (value < 10000) {
    final rest = value % 1000;
    final head = '${digits[value ~/ 1000]}千';
    if (rest == 0) return head;
    if (rest < 100) return '$head零${_zhInt(rest)}';
    return '$head${_zhInt(rest)}';
  }
  return '$value';
}

String _enInt(int value) {
  const small = [
    'zero',
    'one',
    'two',
    'three',
    'four',
    'five',
    'six',
    'seven',
    'eight',
    'nine',
    'ten',
    'eleven',
    'twelve',
    'thirteen',
    'fourteen',
    'fifteen',
    'sixteen',
    'seventeen',
    'eighteen',
    'nineteen',
  ];
  const tens = [
    '',
    '',
    'twenty',
    'thirty',
    'forty',
    'fifty',
    'sixty',
    'seventy',
    'eighty',
    'ninety',
  ];
  if (value < 0) return 'negative ${_enInt(-value)}';
  if (value < 20) return small[value];
  if (value < 100) {
    final name = tens[value ~/ 10];
    final ones = value % 10;
    return ones == 0 ? name : '$name ${small[ones]}';
  }
  if (value < 1000) {
    final head = '${small[value ~/ 100]} hundred';
    final rest = value % 100;
    return rest == 0 ? head : '$head ${_enInt(rest)}';
  }
  if (value < 10000) {
    final head = '${small[value ~/ 1000]} thousand';
    final rest = value % 1000;
    return rest == 0 ? head : '$head ${_enInt(rest)}';
  }
  return '$value';
}

String ttsLanguageTag(
  String languageCode, {
  String? countryCode,
  String? scriptCode,
}) {
  final language = languageCode.toLowerCase();
  final country = countryCode?.toUpperCase();
  if (language == 'zh') {
    if (country == 'TW' || scriptCode == 'Hant') return 'zh-TW';
    return 'zh-CN';
  }
  if (language == 'en') return country == 'GB' ? 'en-GB' : 'en-US';
  if (country != null && country.isNotEmpty) return '$language-$country';
  return language;
}
