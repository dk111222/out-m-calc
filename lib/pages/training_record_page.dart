import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../app/providers.dart';
import '../app/theme.dart';
import '../domain/catalog.dart';
import '../domain/core.dart';
import '../domain/training_record.dart';
import '../l10n/copy.dart';
import '../l10n/trick_zh.dart';
import '../ui/avatars.dart';
import '../ui/kit.dart';

class TrainingRecordDetailPage extends ConsumerStatefulWidget {
  const TrainingRecordDetailPage({super.key, required this.practiceDate});

  final String practiceDate;

  @override
  ConsumerState<TrainingRecordDetailPage> createState() =>
      _TrainingRecordDetailPageState();
}

class _TrainingRecordDetailPageState
    extends ConsumerState<TrainingRecordDetailPage> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      final app = ref.read(appProvider);
      if (!app.trainingReady) app.refreshTraining();
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = ref.watch(appProvider);
    final t = Copy.of(context);
    final learner = app.active;
    final days = app.trainingDays;
    final asked = days.fold<int>(0, (sum, item) => sum + item.questionCount);
    final correct = days.fold<int>(0, (sum, item) => sum + item.correctCount);
    final spent = days.fold<int>(0, (sum, item) => sum + item.durationMs);
    final name =
        learner?.displayName ??
        (days.isEmpty ? t.learnerStem : days.first.childName);
    final avatar =
        learner?.avatar ?? (days.isEmpty ? '' : days.first.childAvatar);
    final grade = learner == null ? '' : t.grade(learner.grade);
    final colors = AppColors.of(context);
    void goHome() => context.go(app.childMode ? '/child' : '/adult');
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        goHome();
      },
      child: PageFrame(
        title: t.practiceRecords,
        showTitle: true,
        leading: IconButton(
          tooltip: t.back,
          onPressed: goHome,
          icon: const Icon(Icons.arrow_back),
        ),
        body: learner == null && days.isEmpty
            ? Text(t.noRecentTraining)
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _RecordHeader(
                    avatarId: avatar,
                    name: name,
                    gradeLabel: grade,
                    days: days.length,
                    questions: asked,
                    accuracy: asked <= 0
                        ? 0
                        : ((correct * 100) / asked).round(),
                    durationMs: spent,
                  ),
                  const SizedBox(height: AppSpace.s12),
                  if (days.isEmpty)
                    Text(t.noRecentTraining)
                  else
                    for (var i = 0; i < days.length; i++) ...[
                      if (i > 0) const SizedBox(height: AppSpace.s12),
                      _PracticeDayCard(
                        label: trainingDateTitle(days[i].practiceDate, t),
                        count: days[i].questionCount,
                        bar: _practiceDayBar(i, colors),
                        children: [
                          for (final practice in days[i].practiceList)
                            _PracticeTile(
                              practice: practice,
                              label: trainingTypeLabel(
                                practice.type,
                                t,
                                app.catalog,
                              ),
                              onPressed: () => showDialog<void>(
                                context: context,
                                builder: (context) => TrainingItemDialog(
                                  practice: practice,
                                  label: trainingTypeLabel(
                                    practice.type,
                                    t,
                                    app.catalog,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                ],
              ),
      ),
    );
  }
}

class _RecordHeader extends StatelessWidget {
  const _RecordHeader({
    required this.avatarId,
    required this.name,
    required this.gradeLabel,
    required this.days,
    required this.questions,
    required this.accuracy,
    required this.durationMs,
  });

  final String avatarId;
  final String name;
  final String gradeLabel;
  final int days;
  final int questions;
  final int accuracy;
  final int durationMs;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final nameStyle = Theme.of(context).textTheme.titleMedium;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppSpace.rLg),
        border: Border.all(color: colors.border),
        boxShadow: colors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                ChildAvatar(id: avatarId, size: 40),
                const SizedBox(width: AppSpace.s12),
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: nameStyle,
                        ),
                      ),
                      if (gradeLabel.isNotEmpty) ...[
                        const SizedBox(width: AppSpace.s8),
                        ChildGradeChip(label: gradeLabel),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: AppSpace.s8),
                Text(
                  Copy.of(context).pick('总计练习$days天', '$days days'),
                  maxLines: 1,
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: colors.textMuted),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: _CountRateTime(
              count: questions,
              accuracy: accuracy,
              durationMs: durationMs,
            ),
          ),
        ],
      ),
    );
  }
}

class _CountRateTime extends StatelessWidget {
  const _CountRateTime({
    required this.count,
    required this.accuracy,
    required this.durationMs,
  });

  final int count;
  final int accuracy;
  final int durationMs;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final style = Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.2);
    return Row(
      children: [
        Expanded(
          child: Text(
            '#$count',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: style,
          ),
        ),
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.check_rounded, size: 16, color: colors.success),
              const SizedBox(width: 2),
              Flexible(
                child: Text(
                  '$accuracy%',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: style,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Icon(Icons.schedule_rounded, size: 16, color: colors.textMuted),
              const SizedBox(width: 2),
              Flexible(
                child: Text(
                  _mmss(durationMs),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: style,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PracticeDayCard extends StatelessWidget {
  const _PracticeDayCard({
    required this.label,
    required this.count,
    required this.bar,
    required this.children,
  });

  final String label;
  final int count;
  final Color bar;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final radius = BorderRadius.circular(AppSpace.rLg);
    final title = Theme.of(context).textTheme.titleMedium;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: colors.cardShadow,
      ),
      child: Material(
        color: colors.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: radius),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: AppSpace.header,
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16),
              decoration: BoxDecoration(
                color: bar,
                border: Border(bottom: BorderSide(color: colors.border)),
              ),
              alignment: Alignment.centerLeft,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: title,
                    ),
                  ),
                  Text(
                    Copy.of(context).pick('$count 题', '$count'),
                    style: title?.copyWith(color: colors.textMuted),
                  ),
                ],
              ),
            ),
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) Divider(height: 1, thickness: 1, color: colors.border),
              children[i],
            ],
          ],
        ),
      ),
    );
  }
}

Color _practiceDayBar(int index, AppColors colors) {
  return switch (index % 4) {
    0 => colors.peach,
    1 => colors.sky,
    2 => colors.butter,
    _ => colors.accent,
  };
}

class _PracticeTile extends StatelessWidget {
  const _PracticeTile({
    required this.practice,
    required this.label,
    required this.onPressed,
  });

  final TrainingPractice practice;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final when = _clock(practice.finishedAt);
    final muted = Theme.of(
      context,
    ).textTheme.bodySmall?.copyWith(color: colors.textMuted);
    return InkWell(
      onTap: onPressed,
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.s16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
                const SizedBox(width: AppSpace.s8),
                Text(when, style: muted),
              ],
            ),
            const SizedBox(height: 6),
            _CountRateTime(
              count: practice.questionCount,
              accuracy: practice.accuracy,
              durationMs: practice.durationMs,
            ),
          ],
        ),
      ),
    );
  }
}

/// One finished practice, shown over the records page.
class TrainingItemDialog extends StatelessWidget {
  const TrainingItemDialog({
    super.key,
    required this.practice,
    required this.label,
  });

  final TrainingPractice practice;
  final String label;

  @override
  Widget build(BuildContext context) {
    final t = Copy.of(context);
    final colors = AppColors.of(context);
    final height = MediaQuery.sizeOf(context).height * 0.46;
    return AlertDialog(
      backgroundColor: colors.surface,
      surfaceTintColor: Colors.transparent,
      title: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(label, textAlign: TextAlign.center),
          const SizedBox(height: AppSpace.s8),
          _PracticeStats(practice: practice),
        ],
      ),
      content: SizedBox(
        width: 320,
        height: height,
        child: ListView.separated(
          itemCount: practice.questionItems.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppSpace.s8),
          itemBuilder: (context, index) {
            return PracticeAnswerRow(item: practice.questionItems[index]);
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(t.close),
        ),
      ],
    );
  }
}

class _PracticeStats extends StatelessWidget {
  const _PracticeStats({required this.practice});

  final TrainingPractice practice;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final style = Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.2);
    return Row(
      children: [
        Expanded(
          child: Text(
            '#${practice.questionCount}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.left,
            style: style,
          ),
        ),
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.check_rounded, size: 16, color: colors.success),
              const SizedBox(width: 2),
              Flexible(
                child: Text(
                  '${practice.accuracy}%',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: style,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: Text(
            _mmss(practice.durationMs),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.right,
            style: style,
          ),
        ),
      ],
    );
  }
}

/// Original problem, the value the child entered, then a check or a cross.
class PracticeAnswerRow extends StatelessWidget {
  const PracticeAnswerRow({super.key, required this.item});

  final TrainingQuestion item;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final line = Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.3);
    final answer = item.userAnswer;
    final mark = item.isCorrect ? Icons.check_rounded : Icons.close_rounded;
    final ink = item.isCorrect ? colors.success : const Color(0xFFE04848);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: FilledProblemText(
            question: item.question,
            result: answer,
            style: line,
          ),
        ),
        const SizedBox(width: AppSpace.s12),
        Icon(mark, size: 28, color: ink),
      ],
    );
  }
}

/// Calendar title for one practice-record card.
String trainingDateTitle(String ymd, Copy t) {
  final date = parseYmd(ymd);
  return t.pick('${date.month}月${date.day}日', '${date.month}/${date.day}');
}

String trainingTypeLabel(String type, Copy t, Catalog catalog) {
  switch (type) {
    case 'daily':
      return t.dailyPractice;
    case 'speed':
      return t.speedDrill;
    case 'repair':
      return t.pick('错题订正', 'Fix a miss');
    case 'scan':
      return t.scanPaper;
    case 'photo':
      return t.pick('拍照批改', 'Photo grade');
  }
  if (type.startsWith('fact:')) return t.factTitle(type.substring(5));
  if (type.startsWith('trick:')) {
    final trick = catalog.byId(type.substring(6));
    if (trick == null) return t.mathTricks;
    return localizeTrick(trick, t).title;
  }
  return t.speedDrill;
}

String _mmss(int milliseconds) {
  final total = milliseconds <= 0 ? 0 : (milliseconds / 1000).round();
  final minutes = (total ~/ 60).toString().padLeft(2, '0');
  final seconds = (total % 60).toString().padLeft(2, '0');
  return '$minutes:$seconds';
}

String _clock(DateTime value) {
  final local = value.toLocal();
  final hour = local.hour.toString().padLeft(2, '0');
  final minute = local.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}

extension on TrainingPractice {
  int get accuracy {
    if (questionCount <= 0) return 0;
    return ((correctCount * 100) / questionCount).round();
  }
}
