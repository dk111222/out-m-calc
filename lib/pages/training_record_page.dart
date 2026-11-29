import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../app/providers.dart';
import '../app/theme.dart';
import '../domain/catalog.dart';
import '../domain/training_record.dart';
import '../l10n/copy.dart';
import '../l10n/trick_zh.dart';
import '../ui/avatars.dart';
import '../ui/kit.dart';

const _correctFill = Color(0xFFE5F6EC);
const _correctInk = Color(0xFF2C6B48);
const _wrongFill = Color(0xFFFDECEA);
const _wrongInk = Color(0xFFA56A64);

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
    final day = _dayFor(app.trainingDays, widget.practiceDate);
    final name = day?.childName ?? learner?.displayName ?? t.learnerStem;
    final avatar = day?.childAvatar ?? learner?.avatar ?? '';
    return PageFrame(
      title: t.practiceRecords,
      leading: IconButton(
        tooltip: t.back,
        onPressed: () => context.go('/child'),
        icon: const Icon(Icons.arrow_back),
      ),
      body: learner == null && day == null
          ? Text(t.noRecentTraining)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    ChildAvatar(id: avatar, size: 56),
                    const SizedBox(width: AppSpace.s12),
                    Expanded(
                      child: Text(
                        name,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.s16),
                _SummaryCard(
                  text: day == null
                      ? t.noRecentTraining
                      : t.trainingSummary(
                          today: widget.practiceDate == app.clock.today,
                          groups: day.practiceList.length,
                          questions: day.questionCount,
                          accuracy: day.accuracy,
                          duration: t.formatDuration(day.durationMs),
                        ),
                ),
                const SizedBox(height: AppSpace.s16),
                if (day == null || day.practiceList.isEmpty)
                  Text(t.noRecentTraining)
                else
                  for (final practice in day.practiceList) ...[
                    _PracticeTile(
                      practice: practice,
                      label: trainingTypeLabel(practice.type, t, app.catalog),
                      onPressed: () => showTrainingItemDetailDialog(
                        context: context,
                        practice: practice,
                        label: trainingTypeLabel(practice.type, t, app.catalog),
                      ),
                    ),
                    const SizedBox(height: AppSpace.s12),
                  ],
              ],
            ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppSpace.rMd),
        border: Border.all(color: colors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.s16),
        child: Text(
          text,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(height: 1.55),
        ),
      ),
    );
  }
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
    final t = Copy.of(context);
    final colors = AppColors.of(context);
    final when = _clock(practice.finishedAt);
    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpace.rMd),
        side: BorderSide(color: colors.border),
      ),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(AppSpace.rMd),
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.s16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 6),
              Text(
                t.pick(
                  '${t.trainingCount(practice.questionCount)} · ${t.trainingRate(practice.accuracy)} · ${t.formatDuration(practice.durationMs)} · $when',
                  '${t.trainingCount(practice.questionCount)} · ${t.trainingRate(practice.accuracy)} · ${t.formatDuration(practice.durationMs)} · $when',
                ),
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: colors.textMuted,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One finished practice, question by question.
class TrainingItemDetailDialog extends StatelessWidget {
  const TrainingItemDetailDialog({
    super.key,
    required this.practice,
    required this.label,
  });

  final TrainingPractice practice;
  final String label;

  bool _cupertino(BuildContext context) {
    final platform = Theme.of(context).platform;
    return platform == TargetPlatform.iOS || platform == TargetPlatform.macOS;
  }

  @override
  Widget build(BuildContext context) {
    final t = Copy.of(context);
    final colors = AppColors.of(context);
    final cupertino = _cupertino(context);
    final height = MediaQuery.sizeOf(context).height * 0.46;
    return AlertDialog.adaptive(
      backgroundColor: colors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      title: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(t.trainingItemDetail, textAlign: TextAlign.center),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: colors.textMuted),
          ),
        ],
      ),
      content: SizedBox(
        width: 320,
        height: height,
        child: Material(
          type: MaterialType.transparency,
          child: ListView.separated(
            itemCount: practice.questionItems.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final item = practice.questionItems[index];
              return _QuestionRow(item: item);
            },
          ),
        ),
      ),
      actions: [
        if (cupertino)
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(context),
            child: Text(t.close),
          )
        else
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(t.close),
          ),
      ],
    );
  }
}

class _QuestionRow extends StatelessWidget {
  const _QuestionRow({required this.item});

  final TrainingQuestion item;

  @override
  Widget build(BuildContext context) {
    final t = Copy.of(context);
    final ink = item.isCorrect ? _correctInk : _wrongInk;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: item.isCorrect ? _correctFill : _wrongFill,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              item.question,
              style: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(height: 1.4),
            ),
            const SizedBox(height: 8),
            Text(
              t.pick(
                '你的答案：${item.userAnswer}',
                'Your answer: ${item.userAnswer}',
              ),
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(height: 1.4),
            ),
            const SizedBox(height: 4),
            Text(
              '${t.correctAnswerLabel}：${item.rightAnswer}',
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(height: 1.4),
            ),
            const SizedBox(height: 6),
            Text(
              item.isCorrect ? t.pick('正确', 'Correct') : t.pick('错误', 'Wrong'),
              style: Theme.of(
                context,
              ).textTheme.labelLarge?.copyWith(color: ink),
            ),
          ],
        ),
      ),
    );
  }
}

/// Opens the question list. A tap outside the dialog does not close it.
Future<void> showTrainingItemDetailDialog({
  required BuildContext context,
  required TrainingPractice practice,
  required String label,
}) {
  return showAdaptiveDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) =>
        TrainingItemDetailDialog(practice: practice, label: label),
  );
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

TrainingDay? _dayFor(List<TrainingDay> days, String date) {
  for (final day in days) {
    if (day.practiceDate == date) return day;
  }
  return null;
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
