/// Turns an English practice-step hint into the current interface language.
///
/// Problems store the English sentence. The training page asks for Chinese
/// when the interface is Chinese, and leaves the stored sentence when it
/// is English.
String localizedStepAsk(String ask, {required bool zh}) {
  if (!zh) return ask;
  final text = ask.trim();
  for (final rule in _rules) {
    final match = rule.$1.firstMatch(text);
    if (match != null) return rule.$2(match);
  }
  return text;
}

final _rules = <(RegExp, String Function(RegExpMatch))>[
  (_re(r'^What number do you start at\?$'), (_) => '从哪个数开始？'),
  (
    _re(r'^What is one more than (.+)\?$'),
    (m) => '${m[1]} 多 1 是多少？',
  ),
  (
    _re(r'^What is one less than (.+)\?$'),
    (m) => '${m[1]} 少 1 是多少？',
  ),
  (
    _re(r'^Start at (.+)\. What number comes next\?$'),
    (m) => '从 ${m[1]} 开始，下一个数是多少？',
  ),
  (
    _re(r'^Start at (.+)\. What number comes just before it\?$'),
    (m) => '从 ${m[1]} 开始，前一个数是多少？',
  ),
  (
    _re(r'^Count on (.+)\. What is (.+)\?$'),
    (m) => '接着数 ${m[1]} 个。${m[2]} 是多少？',
  ),
  (
    _re(r'^Count back (.+)\. What is (.+)\?$'),
    (m) => '倒着数 ${m[1]} 个。${m[2]} 是多少？',
  ),
  (
    _re(r'^How many more does (.+) need to make (\d+)\?$'),
    (m) => '${m[1]} 还差几个凑成 ${m[2]}？',
  ),
  (
    _re(r'^How many does (.+) need to make 10\?$'),
    (m) => '${m[1]} 还差几个到 10？',
  ),
  (
    _re(r'^How many does (.+) need to (?:make|reach) the next ten\?$'),
    (m) => '${m[1]} 还差几个到下一个十？',
  ),
  (
    _re(r'^How many more tens does (.+) need to make 10\?$'),
    (m) => '${m[1]} 个十还差几个十凑成 10 个十？',
  ),
  (_re(r'^What is the same number again\?$'), (_) => '再来一个相同的数是多少？'),
  (
    _re(r'^The whole is (.+)\. What is the whole\?$'),
    (m) => '一共是 ${m[1]}。一共是多少？',
  ),
  (
    _re(r'^One part is (.+)\. What is the other part\?$'),
    (m) => '一部分是 ${m[1]}。另一部分是多少？',
  ),
  (
    _re(r'^One more than that\. What is (.+)\?$'),
    (m) => '再多 1。${m[1]} 是多少？',
  ),
  (
    _re(r'^What do you add to (.+) to make (.+)\?$'),
    (m) => '${m[1]} 加几等于 ${m[2]}？',
  ),
  (
    _re(r'^So what is (.+)\?$'),
    (m) => '那么 ${m[1]} 是多少？',
  ),
  (
    _re(r'^How many tens are in (.+)\?$'),
    (m) => '${m[1]} 里有几个十？',
  ),
  (
    _re(r'^How many whole tens are in (.+)\?$'),
    (m) => '${m[1]} 里有几个整十？',
  ),
  (_re(r'^How many tens is that\?$'), (_) => '那是几个十？'),
  (
    _re(r'^How many hundreds are in (.+)\?$'),
    (m) => '${m[1]} 里有几个百？',
  ),
  (
    _re(r'^One more ten\. What is (.+)\?$'),
    (m) => '再加一个十。${m[1]} 是多少？',
  ),
  (
    _re(r'^One less ten\. What is (.+)\?$'),
    (m) => '少一个十。${m[1]} 是多少？',
  ),
  (
    _re(r'^One more hundred\. What is (.+)\?$'),
    (m) => '再加一个百。${m[1]} 是多少？',
  ),
  (
    _re(r'^One less hundred\. What is (.+)\?$'),
    (m) => '少一个百。${m[1]} 是多少？',
  ),
  (
    _re(r'^After you take that from (.+), what is left\?$'),
    (m) => '从 ${m[1]} 里拿走这些，还剩多少？',
  ),
  (_re(r'^What is 10 plus the leftover\?$'), (_) => '10 加上剩下的是多少？'),
  (
    _re(r'^The ones stay (.+)\. What is (.+)\?$'),
    (m) => '个位还是 ${m[1]}。${m[2]} 是多少？',
  ),
  (
    _re(r'^How many of (.+) are still left to take\?$'),
    (m) => '还要再拿走几个 ${m[1]}？',
  ),
  (
    _re(r'^How far is (.+) below 100\?$'),
    (m) => '${m[1]} 比 100 少多少？',
  ),
  (_re(r'^What is the sum of those two gaps\?$'), (_) => '这两个差加起来是多少？'),
  (_re(r'^What is 200 minus that sum\?$'), (_) => '200 减去这个和是多少？'),
  (
    _re(r'^What is (.+) minus 100\?$'),
    (m) => '${m[1]} 减 100 是多少？',
  ),
  (_re(r'^Add the gap back\. What is the result\?$'), (_) => '把差加回去。结果是多少？'),
  (
    _re(r'^Add another (.+)\. What is (.+)\?$'),
    (m) => '再加一个 ${m[1]}。${m[2]} 是多少？',
  ),
  (
    _re(r'^Double that\. What is (.+)\?$'),
    (m) => '再加倍。${m[1]} 是多少？',
  ),
  (
    _re(r'^Subtract (.+)\. What is (.+)\?$'),
    (m) => '减去 ${m[1]}。${m[2]} 是多少？',
  ),
  (_re(r'^Join them\. What is the product\?$'), (_) => '把它们接起来。积是多少？'),
  (_re(r'^What is the whole product\?$'), (_) => '整个积是多少？'),
  (
    _re(r'^Divide that by (10|100)\. What do you get\?$'),
    (m) => '再除以 ${m[1]}。得到多少？',
  ),
  (
    _re(r'^Write that in front of 25\. What is the square\?$'),
    (_) => '把它写在 25 前面。平方是多少？',
  ),
  (
    _re(r'^What number doubled is (.+)\?$'),
    (m) => '哪个数的两倍是 ${m[1]}？',
  ),
  (
    _re(r'^What is double (.+)\?$'),
    (m) => '${m[1]} 的两倍是多少？',
  ),
  (_re(r'^What is half of that\?$'), (_) => '它的一半是多少？'),
  (
    _re(r'^What is half of (.+)\?$'),
    (m) => '${m[1]} 的一半是多少？',
  ),
  (
    _re(r'^What is that ÷ 10\?$'),
    (_) => '再 ÷ 10 是多少？',
  ),
  (_re(r'^What number do you divide the price by\?$'), (_) => '价格要除以几？'),
  (
    _re(r'^What is (\d+)% of \$(\d+)\?$'),
    (m) => '${m[2]} 美元的 ${m[1]}% 是多少？',
  ),
  (
    _re(r'^What is the ones digit of that sum\?$'),
    (_) => '这个和的个位是几？',
  ),
  (
    _re(r'^What is the ones digit of (.+)\?$'),
    (m) => '${m[1]} 的个位是几？',
  ),
  (
    _re(r'^What is the tenths digit of (.+)\?$'),
    (m) => '${m[1]} 的十分位是几？',
  ),
  (
    _re(r'^What is the hundredths digit of (.+)\?$'),
    (m) => '${m[1]} 的百分位是几？',
  ),
  (
    _re(r'^What are the last two digits of (.+)\?$'),
    (m) => '${m[1]} 的最后两位是多少？',
  ),
  (
    _re(r'^What are the last three digits of (.+)\?$'),
    (m) => '${m[1]} 的最后三位是多少？',
  ),
  (
    _re(r'^Round (.+) to the nearest 10\.$'),
    (m) => '把 ${m[1]} 四舍五入到整十。',
  ),
  (
    _re(r'^Round (.+) to the nearest 100\.$'),
    (m) => '把 ${m[1]} 四舍五入到整百。',
  ),
  (
    _re(r'^Round (.+) to the nearest 1000\.$'),
    (m) => '把 ${m[1]} 四舍五入到整千。',
  ),
  (
    _re(r'^Round (.+) to the nearest tenth\.$'),
    (m) => '把 ${m[1]} 四舍五入到十分位。',
  ),
  (
    _re(r'^Round (.+) to the nearest whole number\.$'),
    (m) => '把 ${m[1]} 四舍五入到整数。',
  ),
  (
    _re(r'^What number has (.+), then (.+), then (.+)\?$'),
    (m) => '先写 ${m[1]}，再写 ${m[2]}，再写 ${m[3]}，这个数是多少？',
  ),
  (
    _re(r'^The (.+) tenths become how many ones\?$'),
    (m) => '${m[1]} 个十分之一变成几个一？',
  ),
  (
    _re(r'^The (.+) tenths become how many\?$'),
    (m) => '${m[1]} 个十分之一变成多少？',
  ),
  (
    _re(r'^How many ones does (.+) tenths make\?$'),
    (m) => '${m[1]} 个十分之一是几个一？',
  ),
  (
    _re(r'^How many ones is (.+) tenths\?$'),
    (m) => '${m[1]} 个十分之一是多少个一？',
  ),
  (
    _re(r'^What is 1/(.+) of (.+)\?$'),
    (m) => '${m[2]} 的 1/${m[1]} 是多少？',
  ),
  (
    _re(r'^How many are left from (.+)\?$'),
    (m) => '${m[1]} 里还剩多少？',
  ),
  (
    _re(r'^What is (.+)\?$'),
    (m) => '${m[1]} 是多少？',
  ),
];

RegExp _re(String source) => RegExp(source);
