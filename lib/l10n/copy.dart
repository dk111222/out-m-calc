import 'package:flutter/material.dart';

import '../domain/core.dart';

/// Chinese system languages use the Chinese interface.
/// English, and every other system language, use English.
String interfaceLanguageCode(Locale? locale) {
  final code = locale?.languageCode.toLowerCase() ?? '';
  return code == 'zh' ? 'zh' : 'en';
}

/// Picks the interface locale the app can actually draw.
Locale resolveInterfaceLocale(Locale? locale, Iterable<Locale> supported) {
  final code = interfaceLanguageCode(locale);
  for (final item in supported) {
    if (item.languageCode == code) return item;
  }
  return Locale(code);
}

class Copy {
  const Copy(this.language);

  final String language;

  bool get zh => language != 'en';

  String pick(String chinese, String english) => zh ? chinese : english;

  static Copy of(BuildContext context) {
    return Localizations.of<Copy>(context, Copy) ?? const Copy('zh');
  }

  String grade(String grade) => gradeLabel(grade, language: language);

  String operation(String operation) =>
      operationLabel(operation, language: language);

  String factTitle(String title) {
    if (!zh) return title;
    switch (title) {
      case 'Adding within 10':
        return '10以内加法';
      case 'Subtracting within 10':
        return '10以内减法';
      case 'Mixed within 10':
        return '10以内混合';
      case 'Adding within 20':
        return '20以内加法';
      case 'Subtracting within 20':
        return '20以内减法';
      case 'Mixed within 20':
        return '20以内混合';
      case 'Adding within 100':
        return '100以内加法';
      case 'Subtracting within 100':
        return '100以内减法';
      case 'Mixed within 100':
        return '100以内混合';
      case 'Multiplication facts':
        return '乘法口诀';
      case 'Division facts':
        return '除法口诀';
      case 'Mixed facts':
        return '混合口诀';
      case 'Two-digit multiplication':
        return '两位数乘法';
      case 'Division':
        return '除法';
      case '10%, 5%, and 1%':
        return '10%、5% 和 1%';
      case 'Decimal tenths':
        return '一位小数';
      case 'Fraction tenths':
        return '分数加减';
      case 'Mixed review':
        return '混合复习';
      default:
        return title;
    }
  }

  String get couldNotSave => pick('没能保存。再试一次。', 'Could not save. Try again.');
  String get parentNeedsThis =>
      pick('需要家长打开这一页。', 'A parent needs to open this.');
  String get chooseGrade => pick('请选择年级。', 'Choose a grade.');
  String get anotherLearner => pick(
    '这台设备开放更多孩子档案后，才能再添加。',
    'Another learner can be added when profiles are included on this device.',
  );
  String get opening =>
      pick('正在这台设备上打开练习。', 'Opening practice on this device.');
  String get tryAgain => pick('再试一次', 'Try again');
  String get whoUses => pick('谁在用这台设备？', 'Who is using this device?');
  String get whoUsesBody => pick(
    '家长或老师先建立孩子档案。也可以不填名字，先试用。',
    'A parent or teacher sets up learners. A guest can practice without a name.',
  );
  String get parentOrTeacher => pick('家长或老师', 'Parent or teacher');
  String get tryAsGuest => pick('先试用', 'Try as a guest');
  String get guest => pick('访客', 'Guest');
  String get learnerStem => pick('学员', 'Learner');
  String get addLearner => pick('添加孩子', 'Add a learner');
  String get editLearner => pick('编辑孩子', 'Edit child');
  String get signInToAddLearner =>
      pick('登录后才能添加孩子。', 'Sign in to add a learner.');
  String get back => pick('返回', 'Back');
  String get name => pick('名字', 'Name');
  String get enterName => pick('输入姓名', 'Enter a name');
  String get gradeWord => pick('年级', 'Grade');
  String get avatarWord => pick('头像', 'Picture');
  String get chooseAvatar => pick('选择头像', 'Choose a picture');
  String get photoAlbum => pick('相册', 'Album');
  String get photoNotSaved =>
      pick('这张照片没能保存。再试一次。', 'The photo could not be saved. Try again.');
  String get kidAvatars => pick('孩子', 'Kids');
  String get animalAvatars => pick('动物', 'Animals');
  String get save => pick('保存', 'Save');
  String get learners => pick('孩子', 'Learners');
  String get settings => pick('设置', 'Settings');
  String get scanPaper => pick('拍照批改', 'Photo check');
  String get addLearnerToStart => pick('先添加一个孩子。', 'Add a learner to start.');
  String get nothingAssigned => pick('今天还没有布置', 'Nothing assigned today');
  String get learnATrick => pick('学一个技巧', 'Learn a trick');
  String get speedDrill => pick('速算训练', 'Speed drill');
  String guestPrefix(String rest) => pick('访客 · $rest', 'Guest · $rest');
  String dayStreak(int count) => pick('连续 $count 天', '$count day streak');
  String get assign => pick('布置', 'Assign');
  String get report => pick('报告', 'Report');
  String get practiceRecords => pick('练习记录', 'Practice');
  String get noRecentTraining =>
      pick('近30天暂无练习记录', 'No practice in the last 30 days.');
  String get weeklyReport => pick('周报', 'Week');
  String get monthlyReport => pick('月报', 'Month');
  String get reportDays => pick('练习天数', 'Days');
  String get reportProblems => pick('题数', 'Problems');
  String get reportAccuracy => pick('正确率', 'Correct');
  String periodQuiet(bool month) => month
      ? pick('这个月没有练习', 'No practice this month')
      : pick('这周没有练习', 'No practice this week');
  String get close => pick('关闭', 'Close');
  String trainingSummary({
    required bool today,
    required int groups,
    required int questions,
    required int accuracy,
    required String duration,
  }) {
    final when = today ? '今日' : '当天';
    return pick(
      '$when共完成 $groups 组练习，总题数：$questions 题，平均正确率：$accuracy%，总用时：$duration',
      '$groups sessions, $questions problems, $accuracy% correct, $duration.',
    );
  }

  String trainingCount(int count) => pick('$count 题', '$count problems');
  String trainingRate(int percent) =>
      pick('正确率 $percent%', '$percent% correct');
  String formatDuration(int milliseconds) {
    final total = milliseconds <= 0 ? 0 : (milliseconds / 1000).round();
    final minutes = total ~/ 60;
    final seconds = (total % 60).toString().padLeft(2, '0');
    return pick('$minutes分$seconds秒', '$minutes min $seconds sec');
  }

  String get trainingStatus => pick('训练情况', 'Training');
  String get learningStage => pick('学习阶段', 'Stage');
  String get trickLibrary => pick('技巧库', 'Trick library');
  String get addLearnerFirst => pick('请先添加孩子。', 'Add a learner first.');
  String get addChildGuide => pick('请先添加孩子', 'Add a child first');
  String get todayPractice => pick('今天的练习', 'Today\'s practice');
  String get skipKept =>
      pick('本周用过一次保留连续天数。', 'This week\'s skip kept the streak.');
  String get streakReset => pick('连续天数已重新开始。', 'The streak started over.');
  String get continueLabel => pick('继续', 'Continue');
  String get mathTricks => pick('速算技巧', 'Math Tricks');
  String get allTricks => pick('技巧', 'Tricks');
  String get facts => pick('口算', 'Facts');
  String get wrongProblems => pick('错题集', 'Mistake book');
  String get saveToMistakeBook => pick('保存到错题集', 'Save to the mistake book');
  String get errorEmpty => pick('太棒啦，没有错题🎉', 'Nice work, no mistakes.');
  String get markMastered => pick('已掌握', 'Learned');
  String get swipeCorrect => pick('已订正', 'Corrected');
  String get swipeReopen => pick('未订正', 'Not fixed');
  String get swipeDelete => pick('删除', 'Delete');
  String get deleteThisWrong => pick('删除这条错题', 'Delete this mistake');
  String get batchManage => pick('管理', 'Manage');
  String get batchDone => pick('完成', 'Done');
  String get redoAll => pick('重做', 'Redo');
  String get wrongTotal => pick('错题总数', 'Mistakes');
  String get redoCorrect => pick('重做正确', 'Fixed');
  String get stillOpen => pick('仍未掌握', 'Still open');
  String get wrongRate => pick('错题正确率', 'Fixed rate');
  String get fixedOverTotal => pick('已订正/总数', 'Fixed / total');
  String get correctionRate => pick('订正率', 'Fixed rate');
  String get last7Days => pick('最近7天', 'Last 7 days');
  String get last30Days => pick('最近30天', 'Last 30 days');
  String get allTime => pick('全部', 'All');
  String get filterTitle => pick('筛选', 'Filter');
  String get exportPdf => pick('导出 PDF', 'Export PDF');
  String get exportPdfFailed => pick('暂时无法导出 PDF', 'Could not export the PDF');
  String get errorStatus => pick('错题状态', 'Status');
  String get errorTime => pick('时间', 'Time');
  String get masteredTag => pick('已掌握', 'Learned');
  String get openTag => pick('待订正', 'To fix');
  String get correctedTag => pick('已订正', 'Corrected');
  String get wrongSource => pick('来源', 'From');
  String get deleteWrongAsk => pick('删除这条错题？', 'Delete this mistake?');
  String get deleteWrongsAsk =>
      pick('删除选中的错题？', 'Delete the selected mistakes?');
  String todayTask(String task) => pick('今日：$task', 'Today: $task');
  String get dailyPractice => pick('每日一练', 'Daily practice');
  String get tenProblems =>
      pick('按当前年级随机出二十道题。', 'Twenty random problems for this grade.');
  String get problemCount => pick('题数', 'Problems');
  String get accuracy => pick('正确率', 'Accuracy');
  String get practiceTime => pick('练习时长', 'Time');
  String get worksheet => pick('练习页', 'Worksheet');
  String get thisGrade => pick('这个年级', 'This grade');
  String get laterGrades => pick('更高年级', 'Later grades');
  String get saveToday => pick('保存今天', 'Save today');
  String get all => pick('全部', 'All');
  String get saved => pick('已收藏', 'Saved');
  String get noTricksYet => pick('这个年级还没有技巧。', 'No tricks for this grade yet');
  String get laterGradeTrick =>
      pick('这个技巧留给更高年级。', 'This trick is for a later grade.');
  String get notReady =>
      pick('这个技巧还不能练习。', 'This trick is not ready to practice yet.');
  String get missingTrick =>
      pick('这台设备上没有这个技巧。', 'This trick is not on this device.');
  String get useThisWhen => pick('何时用', 'When');
  String get notFor => pick('别用', 'Skip');
  String get steps => pick('怎么算', 'How');
  String get startPractice => pick('开始练习', 'Start practice');
  String get trickRange => pick('范围', 'Range');
  String get backToToday => pick('返回首页', 'Back to home');
  String get submit => pick('提交', 'Submit');
  String get yourAnswer => pick('你的答案', 'Your answer');
  String get delete => pick('删除', 'Delete');
  String get deleteLearnerAsk => pick('移除孩子信息', 'Remove this child');
  String removeChildQuestion(String name) =>
      pick('确定要移除【$name】信息吗？', 'Remove $name?');
  String get deleteLearnerBody => pick(
    '删除后该孩子所有速算练习记录、错题、训练汇总数据都会永久清除，无法恢复。',
    'Practice, missed problems, and training summaries for this child are cleared from this device and cannot be brought back.',
  );
  String get removeChildAction => pick('移除', 'Remove');
  String get removeChildDone =>
      pick('已成功移除孩子信息', 'This child has been removed.');
  String get deleteLearnerCode =>
      pick('输入家长密码以删除这个孩子。', 'Enter the parent code to delete this child.');
  String get numbers => pick('数字', 'Numbers');
  String get handwriting => pick('手写', 'Handwriting');
  String get numbersMark => '123';
  String get handwritingMark => pick('写', 'Write');
  String get clearWriting => pick('清除', 'Clear');
  String get handwritingPreparing => pick('正在准备手写。', 'Preparing handwriting.');
  String get handwritingNeedsDownload =>
      pick('手写识别没有准备好。', 'Handwriting is not ready.');
  String get handwritingNeedsNetwork =>
      pick('手写需要联网激活。', 'Handwriting needs a network connection to activate.');
  String get handwritingUnclear =>
      pick('没看清，再写一次。', 'Could not read that. Write it again.');
  String get undo => pick('回退', 'Undo');
  String get notQuite => pick('还不对', 'Not quite');
  String get correct => pick('正确', 'Correct');
  String get wrong => pick('错误', 'Wrong');
  String get previousProblem => pick('上一题', 'Previous');
  String get nextProblem => pick('下一题', 'Next');
  String get working => pick('请稍候', 'Working');
  String get mastered => pick('已掌握', 'Mastered');
  String get timeLeft => pick('剩余时间', 'Time left');
  String get elapsed => pick('总用时', 'Total time');
  String get problemsLeft => pick('剩余题数', 'Problems left');
  String get breakTitle => pick('歇一小会儿', 'Take a little break');
  String get breakBody => pick(
    '伸个懒腰，深呼吸，准备好了就回来。',
    'Stretch, breathe, come back when you\'re ready.',
  );
  String get breakReady => pick('我准备好啦', "I'm ready");
  String nCorrect(int count) => pick('$count 题正确', '$count correct');
  String get newBest => pick('新的个人最好', 'New personal best');
  String best(int count) => pick('个人最好：$count', 'Personal best: $count');
  String get operationWord => pick('运算', 'Operation');
  String get endRoundBy => pick('这一轮怎么结束', 'End the round by');
  String get appearance => pick('外观', 'Appearance');
  String get system => pick('跟随系统', 'System');
  String get light => pick('浅色', 'Light');
  String get dark => pick('深色', 'Dark');
  String get textSize => pick('字号', 'Text size');
  String get small => pick('小', 'Small');
  String get medium => pick('中', 'Medium');
  String get large => pick('大', 'Large');
  String get languageWord => pick('语言', 'Language');
  String get soundEffects => pick('音效', 'Sound effects');
  String get readProblem => pick('读出题目', 'Read the problem');
  String get readProblemBody => pick(
    '用系统语音读出题目，跟这台设备的语言走。按键保持安静。',
    'The problem is spoken in the device language. Keys stay quiet.',
  );
  String get practiceSettings => pick('练习设置', 'Practice settings');
  String get privacyPolicy => pick('隐私政策', 'Privacy policy');
  String get feedback => pick('问题反馈', 'Feedback');
  String get feedbackBody => pick(
    '写下练习或账号上遇到的问题。内容记在这台设备上。',
    'Write what went wrong with practice or the account. It stays on this device.',
  );
  String get feedbackHint => pick('请描述遇到的问题', 'Describe the problem');
  String get feedbackContact => pick('联系方式（选填）', 'Contact (optional)');
  String get feedbackSend => pick('提交', 'Send');
  String get feedbackSaved => pick('已记下，谢谢。', 'Saved. Thank you.');
  String get feedbackAgain => pick('再写一条', 'Write another');
  String get userAgreement => pick('用户协议', 'User agreement');
  String get clearData => pick('清除数据', 'Clear data');
  String get clearDataBody => pick(
    '这会删除本机上所有孩子的学习记录和错题。孩子和账号会保留。',
    'This deletes every child\'s practice and mistakes on this device. The children and the account stay.',
  );
  String get privacyAgreement => pick('隐私协议', 'Privacy agreement');
  String get deleteAll =>
      pick('删除这台设备上的全部数据', 'Delete all data on this device');
  String get deleteAllBody => pick(
    '孩子、练习和家长密码会被清掉。之后应用会重新开始。',
    'Learners, practice, and the parent code will be erased. The app then starts over.',
  );
  String get deleteAccount => pick('删除账号', 'Delete account');
  String get deleteAccountBody => pick(
    '这会删除本机上的家长账号、孩子、练习和家长密码。Google 或 Apple 账号本身还在，只是 Sumlet 不再保存它。Google Play 订阅要在 Play 里另行取消。',
    'This deletes the parent account, children, practice, and the parent code on this device. The Google or Apple account itself stays; Sumlet no longer keeps it. A Google Play subscription stays until it is canceled in Play.',
  );
  String get deleteGuestAccountBody => pick(
    '这会清除本机游客数据、孩子和练习。之后可以重新以游客练习。游客没有登录密码。',
    'This clears local guest data, children, and practice. You can play as a guest again afterward. Guests do not have a sign-in password.',
  );
  String get deleteAccountCode => pick(
    '输入你在设置里保存的四位家长密码。',
    'Enter the four-digit parent code saved in Settings.',
  );
  String get signInWithGoogle => pick('使用 Google 登录', 'Sign in with Google');
  String get signInWithApple => pick('通过 Apple 登录', 'Sign in with Apple');
  String get signInUnavailable => pick(
    '请在 Android 手机或 iPhone 上登录。',
    'Sign in on an Android phone or an iPhone.',
  );
  String get signInFailed => pick(
    '没有拿到账号信息。请再试一次。',
    'No account information came back. Please try again.',
  );
  String get accountAlreadyOnDevice => pick(
    '这台设备上已有账号登录。请先退出登录，再用另一个账号登录。孩子和练习会留在本机。',
    'This device already has an account signed in. Sign out first, then sign in with another account. Children and practice stay on this device.',
  );
  String get notSignedIn => pick('尚未登录。', 'Not signed in.');
  String get notSignedInTitle => pick('未登录', 'Not signed in');
  String get signIn => pick('登录', 'Sign in');
  String get signOut => pick('退出登录', 'Sign out');
  String get switchAccount => pick('切换账号', 'Switch account');
  String get signOutBody => pick(
    '退出后可以再次登录。练习会留在这台设备上。',
    'You can sign in again. Practice stays on this device.',
  );
  String get childrenSection => pick('孩子管理', 'Children');
  String get noChildrenYet => pick('还没有孩子。', 'No children yet.');
  String get familyReport => pick('查看报告', 'View report');
  String get familyReportTitle => pick('孩子们汇总报告', 'Children\'s summary');
  String get accountSettings => pick('账号设置', 'Account');
  String get accountDetail => pick('账号详情', 'Account');
  String get accountWord => pick('账号', 'Account');
  String accountNameWrap(String name) => pick('($name)', ' ($name)');
  String get aboutUs => pick('关于我们', 'About');
  String get editAvatar => pick('编辑头像', 'Edit photo');
  String get cropAvatar => pick('裁剪头像', 'Crop photo');
  String get previewAvatar => pick('预览', 'Preview');
  String get aboutBody => pick(
    'Sumlet 帮孩子在这台设备上练习速算。账号、孩子和练习都留在本机。',
    'Sumlet helps a child practice mental math on this device. The account, children, and practice stay on this device.',
  );
  String loginMethod(String? provider) {
    switch (provider) {
      case 'google':
        return pick('Google登录', 'Google');
      case 'apple':
        return pick('Apple登录', 'Apple');
      case 'guest':
        return pick('游客', 'Guest');
      default:
        return parentAccount;
    }
  }

  String learnerLimitMessage(String? provider) {
    if (provider == 'guest') {
      return pick('游客账号最多添加1名孩子', 'A guest account can add 1 child.');
    }
    return pick('已达到孩子数量上限（最多3名）', 'This account can add up to 3 children.');
  }

  String get closeAccount => pick('注销账户', 'Delete account');
  String get signedInLabel => pick('已登录', 'Signed in');
  String get chooseSignIn => pick('登录方式', 'Sign-in method');
  String get localGuest => pick('本地游客', 'Local guest');
  String get signInWithGuest => pick('本地游客', 'Continue as a local guest');
  String get googleOnAndroid => pick('用于 Android 手机', 'For Android phones');
  String get appleOnIphone => pick('用于 iPhone', 'For iPhones');
  String get guestStaysHere =>
      pick('只保存在这台设备上，不上传。', 'Stays on this device and is not uploaded.');
  String get userPolicy => pick('用户政策', 'User policy');
  String get tapToSignIn => pick('点击登录', 'Tap to sign in');
  String signedInAs(String who) => pick('已登录：$who', 'Signed in as $who.');
  String get googleAccount => pick('Google 账号', 'Google account');
  String get appleAccount => pick('Apple 账号', 'Apple account');
  String get parentAccount => pick('家长账号', 'Parent account');
  String get wrongPracticeSignIn => pick(
    '错题练习需要家长登录。Android 使用 Google，iPhone 使用 Apple。登录只保存在这台设备上。',
    'Wrong-problem practice needs a parent sign-in. Android uses Google. iPhone uses Apple. The sign-in stays on this device.',
  );
  String get parentCode => pick('家长密码', 'Parent code');
  String get parentCodeDigits => pick('请输入四位数字。', 'Enter four digits.');
  String get parentCodeWrong =>
      pick('家长密码不正确。', 'That parent code is not right.');
  String parentCodeWait(int seconds) =>
      pick('$seconds 秒后再试。', 'Try again in $seconds seconds.');
  String get takePhoto => pick('拍照', 'Take a photo');
  String get choosePhoto => pick('从相册选择', 'Choose a photo');
  String get confirmRegion => pick('确认', 'Confirm');
  String get retakePhoto => pick('重拍', 'Retake');
  String get wrongAnalysis => pick('错题分析', 'Wrong-problem analysis');
  String get noWrongsOnPage =>
      pick('这页没有错题。', 'No wrong problems on this page.');
  String get correctAnswerLabel => pick('正确答案', 'Correct answer');
  String get howToSolve => pick('解法', 'How');
  String get practiceFive => pick('再练 5 题', 'Practice 5 more');
  String get home => pick('首页', 'Home');
  String get practice => pick('练习', 'Practice');
  String get me => pick('我的', 'Me');
  String get cancel => pick('取消', 'Cancel');
  String masteredTitle(String title) => pick('已掌握 $title', 'Mastered $title');
  String speedBestTitle(int count) =>
      pick('速算个人最好：$count 题正确', 'Speed Drill personal best: $count correct');
  String get signInHeadline => pick('来练习口算吧！', "Let's practice math!");
  String get signInPrivacyNote => pick(
    '每个孩子的信息都留在这台设备上。我们不收集孩子的私人信息。',
    'Every child\'s information stays on this device. '
        'We do not collect any child\'s private information.',
  );
  String get continueWithGoogle => pick('使用 Google 继续', 'Continue with Google');
  String get continueWithApple => pick('使用 Apple 继续', 'Continue with Apple');
  String get playAsGuest => pick('以访客练习', 'Play as Guest');
  String get termsOfService => pick('服务条款', 'Terms of Service');
  String get signInCanceled => pick('登录已取消。', 'Sign-in was canceled.');
  String get signInGoogleServicesMissing => pick(
    '这台手机没有 Google 服务。请先安装 GMS。',
    'This phone has no Google Play services. Install GMS first.',
  );
  String get signInGoogleServicesDisabled => pick(
    'Google 服务已关闭。请先在系统设置里打开。',
    'Google Play services are turned off. Turn them on in Settings.',
  );
  String get signInGoogleServicesOutdated => pick(
    'Google 服务需要更新。请先更新后再登录。',
    'Update Google Play services, then sign in.',
  );
  String get signInNetwork =>
      pick('网络不通。连上网络后再试。', 'No network. Connect and try again.');
  String get signInGoogleAccount => pick(
    '请先在系统里登录一个 Google 账号。',
    'Sign in to a Google account on this phone first.',
  );
  String get signInGoogleFailed => pick(
    '使用 Google 登录没有完成。请再试一次。',
    'Google sign-in did not finish. Please try again.',
  );
  String get signInGoogleMisconfigured => pick(
    'Google 登录配置不匹配。请在 Google Cloud 为包名 com.ga.math 登记 Play「应用签名」证书的 SHA-1，并确认 OAuth 同意屏幕已加当前账号为测试用户。',
    'Google sign-in is misconfigured. In Google Cloud, register the Play App Signing SHA-1 for package com.ga.math, and add this account as an OAuth test user if the consent screen is still in testing.',
  );
  String get signInAppleFailed => pick(
    '使用 Apple 登录没有完成。请再试一次。',
    'Apple sign-in did not finish. Please try again.',
  );
  String get signInAppleUnavailable =>
      pick('这台设备不能使用 Apple 登录。', 'This device cannot use Sign in with Apple.');
  String get signInAppleAccount => pick(
    '请先在系统设置里登录 Apple ID。',
    'Sign in with an Apple ID in Settings first.',
  );
  String get signInGuestFailed =>
      pick('以访客练习没有完成。请再试一次。', 'Guest play did not start. Please try again.');
  String get signInSaveFailed => pick(
    '登录结果没能保存在这台设备上。请再试一次。',
    'The sign-in could not be saved on this device. Please try again.',
  );
  String get signInAccountExists => pick(
    '这台设备上已有账号登录。请先退出登录，再用新的账号登录。',
    'This device already has an account signed in. Sign out first, then sign in with the new account.',
  );
  String get homeRecords => pick('记录', 'Records');
  String get homeMistakes => pick('错题', 'Mistakes');
  String get homeCheckWork => pick('批改', 'Check work');
  String get switchToNumbers => pick('切换到数字键盘', 'Switch to number keyboard');
  String get switchToHandwriting =>
      pick('切换到手写输入', 'Switch to handwriting input');
  String decrease(String label) => pick('减少$label', 'Decrease $label');
  String increase(String label) => pick('增加$label', 'Increase $label');
  String get wrongAnswerReview => pick('错题讲解', 'Wrong Answer Review');
  String get yourAnswerTitle => pick('你的答案', 'Your Answer');
  String get correctAnswerTitle => pick('正确答案', 'Correct Answer');
  String get markMasteredAction => pick('已掌握', 'Learned');
  String get wrongPracticeParent => pick(
    '错题练习需要家长先登录。',
    'Wrong-problem practice needs a parent to sign in first.',
  );
  String get wrongPracticeSubscribe => pick(
    '错题练习需要 Google Play 订阅。日常练习仍然免费。',
    'Wrong-problem practice needs a Google Play subscription. Daily practice stays free.',
  );
  String get subscribe => pick('会员升级', 'Upgrade membership');
  String get photoNeedsMembership => pick(
    '拍照批改需要会员。升级会员后即可使用。',
    'Photo grading needs a membership. Upgrade to use it.',
  );
  String get handwritingNeedsMembership => pick(
    '手写输入需要会员。升级会员后即可使用。',
    'Handwriting needs a membership. Upgrade to use it.',
  );
  String get subscribeNeedAccount => pick('请先登录账号', 'Sign in to an account first.');
  String get subscriptionTitle => pick('会员升级', 'Upgrade membership');
  String get subscriptionBody => pick(
    '升级会员后，可解锁拍照批改、手写输入等功能。',
    'Upgrade to unlock photo grading, handwriting, and more.',
  );
  String get subscriptionPayNote => pick(
    '付款由 Google Play 完成，Sumlet 不保存银行卡。',
    'Payment is handled by Google Play. Sumlet does not store a card.',
  );
  String get subscriptionOn => pick('订阅有效', 'Subscription active');
  String get subscriptionRestore => pick('恢复购买', 'Restore purchases');
  String get subscriptionManage => pick('在 Google Play 中管理', 'Manage in Google Play');
  String get subscriptionPay => pick('订阅会员', 'Subscribe');
  String get subscriptionRegionBlocked =>
      pick('该地址无法订阅', 'Not available in this region');
  String get subscriptionMissing => pick(
    'Google Play 没有返回可购买的订阅。请在 Play Console 核对商品 ID 必须是 sumlet_plus_monthly 与 sumlet_plus_annual（不能改成别的字符串），订阅和基础方案都要为「有效」并设好价格；把当前 Google 账号加为许可测试人员；用内部测试轨道安装的正式签名包打开（侧载的 debug 包通常读不到商品）。',
    'Google Play returned no buyable subscription. In Play Console the product ids must be exactly sumlet_plus_monthly and sumlet_plus_annual, each with an Active base plan and prices. Add this Google account as a license tester, and open a build installed from the internal testing track (a sideloaded debug build usually cannot see the products).',
  );
  String get subscriptionUnavailable => pick(
    '这台手机现在连不上 Google Play 结算。',
    'This phone cannot reach Google Play billing right now.',
  );
  String get subscriptionCanceled => pick('购买已取消。', 'The purchase was canceled.');
  String get subscriptionPending => pick(
    '付款还在处理。完成后错题练习会打开。',
    'The payment is still processing. Wrong-problem practice opens when it finishes.',
  );
  String get subscriptionFailed =>
      pick('购买没有完成。请再试一次。', 'The purchase did not finish. Try again.');
  String get subscriptionParent => pick(
    '请家长输入密码后再订阅。',
    'A parent enters the code before subscribing.',
  );
  String get planAnnual => pick('年套餐', 'Yearly');
  String get planMonthly => pick('月套餐', 'Monthly');
  String subscriptionRenews(String price, String period) => pick(
    '$price，$period。在 Google Play 取消前会自动续订。',
    '$price, $period. It renews until you cancel in Google Play.',
  );
  String subscriptionTrial(String trial, String price, String period) => pick(
    '先免费 $trial，之后 $price，$period。在 Google Play 取消前会自动续订。',
    'Free for $trial, then $price, $period. It renews until you cancel in Google Play.',
  );
  String billingPeriodPhrase(String iso) {
    switch (iso) {
      case 'P1M':
        return pick('每月', 'each month');
      case 'P1Y':
        return pick('每年', 'each year');
      case 'P1W':
      case 'P7D':
        return pick('每周', 'each week');
      case 'P2W':
      case 'P14D':
        return pick('每两周', 'every two weeks');
      default:
        return iso;
    }
  }

  String billingLength(String iso) {
    switch (iso) {
      case 'P1M':
        return pick('1 个月', '1 month');
      case 'P1Y':
        return pick('1 年', '1 year');
      case 'P1W':
      case 'P7D':
        return pick('7 天', '7 days');
      case 'P3D':
        return pick('3 天', '3 days');
      case 'P14D':
      case 'P2W':
        return pick('14 天', '14 days');
      default:
        return iso;
    }
  }
  String get setPin => pick('设置一个四位密码。', 'Set a four-digit code.');
  String get enterCurrentPin =>
      pick('输入现在的家长密码。', 'Enter the current parent code.');
  String get setNewPinBody => pick('设置一个新的四位密码。', 'Set a new four-digit code.');
  String get includedOnDevice => pick(
    '打印和更多孩子档案已包含在这台设备上。',
    'Printing and extra learners are included on this device.',
  );
  String get enterPinToDeleteAll => pick(
    '输入你在设置里保存的四位家长密码，删除这台设备上的全部数据。',
    'Enter the four-digit parent code from Settings to delete everything on this device.',
  );
  String get signInFirst => pick('请先登录。', 'Sign in first.');
  String get createAccountFirst => pick('请先创建账号。', 'Create an account first.');
  String get emailNotOnDevice =>
      pick('这个邮箱不是这台设备上的账号。', 'That email is not the account on this device.');
  String get passwordMismatch => pick('密码不对。', 'That password does not match.');
  String get enterEmail => pick('请输入邮箱地址。', 'Enter an email address.');
  String get passwordTooShort =>
      pick('至少 8 个字符。', 'Use at least 8 characters.');
  String get passwordsDoNotMatch =>
      pick('两次密码不一致。', 'Those passwords do not match.');
  String get deviceHasAccount =>
      pick('这台设备上已有账号。', 'This device already has an account.');
  String get photoGradeTitle => pick('拍照批改', 'Photo grade');
  String get gradeThisPage => pick('批改这一页', 'Grade this page');
  String get photoCheckConsentTitle =>
      pick('发给 Google 批改', 'Send this page to Google');
  String get photoCheckConsentBody => pick(
    '批改会把这一页作业照片发给 Google Gemini，用来读出题目和答案。照片可能包含孩子写的字。Sumlet 不把照片存到自己的服务器。',
    'Grading sends this homework photo to Google Gemini so the problems and answers can be read. The photo can include a child\'s writing. Sumlet does not keep the photo on a Sumlet server.',
  );
  String get sendToGoogle => pick('发送', 'Send');
  String get saveAndCollect => pick('保存并收录错题', 'Save & Collect Errors');
  String get gradingPage => pick('正在批改这一页…', 'Grading this page…');
  String get dragCorners => pick(
    '把四角拖到纸的边上，再批改。',
    'Drag the corners onto the paper, then grade the page.',
  );
  String get takeHomeworkPhoto =>
      pick('拍一张作业。', 'Take a photo of a homework page.');
  String get cameraOff => pick(
    '相机权限关着。请在系统设置里允许 Sumlet 使用相机，然后再拍。',
    'Camera access is off. Allow the camera for Sumlet in Settings, then try the photo again.',
  );
  String get cameraFailed =>
      pick('相机打不开。再试一次。', 'The camera could not open. Try again.');
  String get noProblemsOnPhoto => pick(
    '这页没有认出题目。换一张更清楚的照片。',
    'No problems were found on this page. Try a clearer photo.',
  );
  String get photoSaved => pick(
    '批改照片已存入相册。错题在错题本里。',
    'The graded photo is in the album. Missed problems are in the mistake book.',
  );
  String get photoAlbumFailed => pick(
    '练习和错题已保存，照片没能写入相册。',
    'The practice and missed problems were saved. The photo could not be added to the album.',
  );
  String get couldNotReadLine => pick('没看清', 'Could not read');
  String get lineCorrect => pick('正确', 'Correct');
  String get lineNotCorrect => pick('不正确', 'Not correct');
  String lineAnswer(String value) => pick('答案：$value', 'Answer: $value');
  String lineRight(String value) => pick('正确：$value', 'Correct: $value');
  String get photoNeedsNetwork => pick(
    '网络请求失败，拍照批改需要联网。',
    'Network request failed, photo grading requires internet.',
  );
  String get photoNotSetUp =>
      pick('这台设备还不能拍照批改。', 'Photo grading is not set up on this device.');
  String get photoGradeUnreadable => pick(
    '批改结果读不出来。再拍一次。',
    'The grading result could not be read. Try the photo again.',
  );
  String get photoGradeFailed =>
      pick('批改没有完成。再试一次。', 'Photo grading could not finish. Try again.');
  String get ok => pick('好', 'OK');
}

class CopyDelegate extends LocalizationsDelegate<Copy> {
  const CopyDelegate();

  @override
  bool isSupported(Locale locale) =>
      locale.languageCode == 'zh' || locale.languageCode == 'en';

  @override
  Future<Copy> load(Locale locale) async => Copy(locale.languageCode);

  @override
  bool shouldReload(CopyDelegate old) => false;
}
