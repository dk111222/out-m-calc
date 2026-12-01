import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:printing/printing.dart';

import '../app/providers.dart';
import '../app/theme.dart';
import '../domain/core.dart';
import '../domain/learning_report.dart';
import '../domain/training_record.dart';
import '../export/report_pdf.dart';
import '../l10n/copy.dart';
import '../ui/avatars.dart';
import '../ui/kit.dart';

class ChildrenReportPage extends ConsumerStatefulWidget {
  const ChildrenReportPage({super.key, this.learnerId});

  final String? learnerId;

  @override
  ConsumerState<ChildrenReportPage> createState() => _ChildrenReportPageState();
}

class _ChildSource {
  _ChildSource({
    required this.id,
    required this.name,
    required this.grade,
    required this.avatar,
    required this.streak,
    required this.practices,
  });

  final String id;
  final String name;
  final String grade;
  final String avatar;
  final int streak;
  final List<TrainingPractice> practices;
}

class _ChildrenReportPageState extends ConsumerState<ChildrenReportPage> {
  final _header = GlobalKey();
  final _span = GlobalKey();
  final _blocks = _ReportBlocks();
  var _loading = true;
  String? _error;
  var _month = false;
  var _metric = _Metric.problems;
  String? _selected;
  List<_ChildSource> _children = const [];
  var _sharing = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(ChildrenReportPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final id = widget.learnerId;
    if (id != null &&
        id != _selected &&
        _children.any((child) => child.id == id)) {
      _applySelection(id);
    }
  }

  Future<void> _load() async {
    try {
      final rows = await ref.read(appProvider).learningSources();
      if (!mounted) return;
      final children = [
        for (final row in rows)
          _ChildSource(
            id: row.id,
            name: row.name,
            grade: row.grade,
            avatar: row.avatar,
            streak: row.streak,
            practices: row.practices,
          ),
      ];
      final active = ref.read(appProvider).activeLearnerId;
      final requested = widget.learnerId;
      final id = children.any((child) => child.id == requested)
          ? requested
          : children.any((child) => child.id == active)
          ? active
          : (children.isEmpty ? null : children.first.id);
      setState(() {
        _children = children;
        _loading = false;
        _error = null;
      });
      if (id != null) _applySelection(id);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = Copy.of(context).couldNotSave;
      });
    }
  }

  void _applySelection(String id) {
    setState(() => _selected = id);
  }

  _ChildSource? get _child {
    for (final child in _children) {
      if (child.id == _selected) return child;
    }
    return null;
  }

  LearningReport? _reportFor(_ChildSource child) {
    return buildLearningReport(
      today: ref.read(appProvider).clock.today,
      month: _month,
      practices: child.practices,
      streak: child.streak,
    );
  }

  Future<void> _start(SpeedConfig config, {String recordType = 'speed'}) async {
    final child = _child;
    if (child == null) return;
    final app = ref.read(appProvider);
    if (app.activeLearnerId != child.id) await app.enterChild(child.id);
    await ref.read(speedProvider).start(config, recordType: recordType);
    if (mounted) context.go('/speed/run');
  }

  Future<Uint8List?> _capture(GlobalKey key) async {
    final boundary =
        key.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) return null;
    final image = await boundary.toImage(pixelRatio: 2);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return data?.buffer.asUint8List();
  }

  Future<void> _export({required bool share}) async {
    if (_sharing || _child == null) return;
    final child = _child!;
    final report = _reportFor(child);
    if (report == null) return;
    final box = _header.currentContext?.findRenderObject() as RenderBox?;
    final width = box?.hasSize == true
        ? box!.size.width
        : MediaQuery.sizeOf(context).width - AppSpace.s16 * 2;
    setState(() => _sharing = true);
    final text = _ReportText(Copy.of(context));
    final cards = _pdfCards(
      child: child,
      report: report,
      text: text,
      onStart: (config, recordType) => _start(config, recordType: recordType),
    );
    final overlay = Overlay.of(context);
    final pngs = <Uint8List>[];
    try {
      for (final card in cards) {
        final key = GlobalKey();
        final entry = OverlayEntry(
          builder: (context) => Positioned(
            left: 0,
            top: 0,
            width: width,
            child: IgnorePointer(
              child: Opacity(
                opacity: 0.01,
                child: Material(
                  color: AppColors.of(context).bg,
                  child: RepaintBoundary(key: key, child: card),
                ),
              ),
            ),
          ),
        );
        overlay.insert(entry);
        try {
          await WidgetsBinding.instance.endOfFrame;
          await WidgetsBinding.instance.endOfFrame;
          final png = await _capture(key);
          if (png != null) pngs.add(png);
        } finally {
          entry.remove();
        }
      }
      if (pngs.isEmpty) throw StateError('empty');
      final pdf = await reportCardsPdf(pngs);
      if (share) {
        await Printing.sharePdf(bytes: pdf, filename: 'stepmath-report.pdf');
      } else {
        await Printing.layoutPdf(
          onLayout: (_) async => pdf,
          name: 'stepmath-report.pdf',
        );
      }
    } catch (_) {
      if (mounted) setState(() => _error = Copy.of(context).couldNotSave);
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  List<Widget> _pdfCards({
    required _ChildSource child,
    required LearningReport report,
    required _ReportText text,
    required void Function(SpeedConfig config, String recordType) onStart,
  }) {
    final cards = <Widget>[
      _SelectedChildCard(child: child, text: text),
      _SpanBar(month: _month, text: text, onMonth: (_) {}),
      _OverviewCard(report: report, text: text),
    ];
    if (report.quiet) {
      cards.add(
        _EmptyReport(
          report: report,
          text: text,
          onStart: () => onStart(dailyPractice(child.grade), 'daily'),
        ),
      );
      return cards;
    }
    for (final metric in _Metric.values) {
      cards.add(
        _ChartCard(
          report: report,
          month: _month,
          metric: metric,
          text: text,
          onMetric: (_) {},
          forExport: true,
        ),
      );
    }
    final skills = _skills(report);
    if (skills.isNotEmpty) {
      cards.add(
        _Section(
          tight: true,
          title: text.operations,
          child: Column(
            children: [
              for (final stat in skills)
                _SkillRow(stat: stat, label: text.skill(stat.key), text: text),
            ],
          ),
        ),
      );
    }
    if (report.topWrongs.isNotEmpty) {
      cards.add(
        _Section(
          tight: true,
          title: text.wrongs,
          child: _WrongBlock(report: report, text: text),
        ),
      );
    }
    if (report.badges.isNotEmpty) {
      cards.add(
        _Section(
          title: text.badges,
          child: _Badges(report: report, text: text),
        ),
      );
    }
    return cards;
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(appProvider, (previous, next) {
      if (previous?.trainingDays != next.trainingDays && !_loading) _load();
      if (widget.learnerId != null) return;
      final id = next.activeLearnerId;
      if (id != null &&
          id != _selected &&
          _children.any((child) => child.id == id)) {
        _applySelection(id);
      }
    });
    final t = Copy.of(context);
    final text = _ReportText(t);
    final child = _child;
    final report = child == null ? null : _reportFor(child);
    final canShare = report != null && !report.quiet;
    return PageFrame(
      title: t.report,
      banner: _error,
      padding: const EdgeInsets.fromLTRB(
        AppSpace.s16,
        0,
        AppSpace.s16,
        AppSpace.s16,
      ),
      body: _loading
          ? const SkeletonBlock()
          : _children.isEmpty
          ? Text(t.addLearnerFirst)
          : child == null || report == null
          ? const SizedBox.shrink()
          : Stack(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    RepaintBoundary(
                      key: _header,
                      child: _SelectedChildCard(child: child, text: text),
                    ),
                    const SizedBox(height: AppSpace.s8),
                    RepaintBoundary(
                      key: _span,
                      child: _SpanBar(
                        month: _month,
                        text: text,
                        onMonth: (month) => setState(() => _month = month),
                      ),
                    ),
                    const SizedBox(height: AppSpace.s8),
                    _ReportBody(
                      blocks: _blocks,
                      child: child,
                      report: report,
                      month: _month,
                      metric: _metric,
                      text: text,
                      onMetric: (metric) => setState(() => _metric = metric),
                      onStart: (config, recordType) =>
                          _start(config, recordType: recordType),
                      onWrongs: () async {
                        final app = ref.read(appProvider);
                        if (app.activeLearnerId != child.id) {
                          await app.enterChild(child.id);
                        }
                        if (context.mounted) context.go('/review');
                      },
                    ),
                  ],
                ),
                if (canShare)
                  Positioned(
                    top: 0,
                    right: 0,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: text.share,
                          onPressed: () => _export(share: true),
                          icon: const Icon(Icons.share_outlined),
                        ),
                        IconButton(
                          tooltip: text.exportPdf,
                          onPressed: () => _export(share: false),
                          icon: const Icon(Icons.picture_as_pdf_outlined),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}

enum _Metric { problems, accuracy, time }

class _ReportText {
  const _ReportText(this.copy);

  final Copy copy;

  String pick(String zh, String en) => copy.pick(zh, en);

  String get weekly => pick('周报', 'Weekly');
  String get monthly => pick('月报', 'Monthly');
  String get sessions => pick('完成场次', 'Sessions completed');
  String get problems => pick('做题总数', 'Total problems solved');
  String get accuracy => pick('整体正确率', 'Overall accuracy');
  String get chartProblems => pick('做题数', 'Problems solved');
  String get chartAccuracy => pick('正确率', 'Accuracy');
  String get chartTime => pick('时长', 'Time');
  String get trend => pick('练习趋势', 'Progress trend');
  String get operations => pick('能力拆解', 'Skill breakdown');
  String get wrongs => pick('薄弱知识点', 'Weak areas');
  String get badges => pick('成就', 'Achievements');
  String get share => pick('分享报告', 'Share report');
  String get exportPdf => pick('导出 PDF', 'Export PDF');
  String get viewWrongs => pick('查看错题', 'View wrong problems');
  String get startPractice => pick('开始练习', 'Start practice');
  String suggestion(LearningReport report) {
    final focus = report.focusKey;
    if (report.quiet) return '';
    if (focus != null) {
      return pick(
        '这个周期，${skill(focus)}可以再多练一练，你已经做得很好啦。',
        'A little more ${skill(focus)} this period is enough. You are doing well.',
      );
    }
    return pick(
      '这个节奏很适合你，照这样练就很棒。',
      'This pace suits you. Keeping it up is wonderful.',
    );
  }

  String get emptyTitle => pick('这个周期还没有练习。', 'No practice this period.');
  String get emptyBody => pick(
    '完成第一次练习后，这里会显示进步报告。',
    'Complete your first session to see your progress report.',
  );
  String streak(int days) => pick('$days天', '$days days');

  String level(SkillLevel value) => switch (value) {
    SkillLevel.mastered => pick('熟练掌握', 'Mastered'),
    SkillLevel.developing => pick('稳步提升', 'Developing'),
    SkillLevel.needsPractice => pick('需要练习', 'Needs practice'),
  };

  String skill(String key) => switch (key) {
    'addition' => pick('加法', 'Addition'),
    'subtraction' => pick('减法', 'Subtraction'),
    'multiplication' => pick('乘法', 'Multiplication'),
    'division' => pick('除法', 'Division'),
    'percent' => pick('百分数', 'Percent'),
    'decimal' => pick('小数', 'Decimals'),
    'fraction' => pick('分数', 'Fractions'),
    'sums-10' => pick('10 以内加法', 'Sums within 10'),
    'sums-20' => pick('20 以内加法', 'Sums within 20'),
    'sums-100' => pick('100 以内加法', 'Sums within 100'),
    'sums-wide' => pick('更大的加法', 'Larger sums'),
    'diff-10' => pick('10 以内减法', 'Subtraction within 10'),
    'diff-20' => pick('20 以内减法', 'Subtraction within 20'),
    'diff-100' => pick('100 以内减法', 'Subtraction within 100'),
    'diff-wide' => pick('更大的减法', 'Larger differences'),
    'times-facts' => pick('乘法口诀', 'Multiplication facts'),
    'times-wide' => pick('两位数乘法', 'Larger multiplication'),
    'divide-facts' => pick('除法口诀', 'Division facts'),
    'divide-wide' => pick('更大的除法', 'Larger division'),
    'carrying' => pick('进位加法', 'Addition with carrying'),
    'borrowing' => pick('退位减法', 'Subtraction with borrowing'),
    'basic' => pick('基础', 'Basic'),
    'intermediate' => pick('进阶', 'Intermediate'),
    'challenge' => pick('挑战', 'Challenge'),
    _ => key,
  };

  String badge(String key) => switch (key) {
    'perfect' => pick('全对一轮', 'Perfect round'),
    'speed' => pick('速度之星', 'Speed star'),
    'consistent' => pick('坚持练习', 'Consistent learner'),
    _ => key,
  };

  String pace(int? ms) {
    if (ms == null || ms <= 0) return pick('—', '—');
    final seconds = ms / 1000;
    final shown = seconds < 10
        ? seconds.toStringAsFixed(1)
        : seconds.round().toString();
    return pick('$shown 秒', '${shown}s');
  }

  String lastLine(LearningReport report) {
    final at = report.lastPracticeAt;
    if (at == null) return '';
    final day = formatYmd(at.toLocal());
    final rate = report.lastAccuracy;
    if (rate == null) {
      return pick('上次练习：$day', 'Last practice: $day');
    }
    return pick('上次练习：$day，正确率 $rate%', 'Last practice: $day, $rate% correct.');
  }
}

class _SpanBar extends StatelessWidget {
  const _SpanBar({
    required this.month,
    required this.text,
    required this.onMonth,
  });

  final bool month;
  final _ReportText text;
  final ValueChanged<bool> onMonth;

  @override
  Widget build(BuildContext context) {
    return _LineToggle<bool>(
      height: 28,
      options: [(text.weekly, false), (text.monthly, true)],
      selected: month,
      onChanged: onMonth,
    );
  }
}

class _LineToggle<T> extends StatelessWidget {
  const _LineToggle({
    required this.options,
    required this.selected,
    required this.onChanged,
    this.height = 36,
  });

  final List<(String, T)> options;
  final T selected;
  final ValueChanged<T> onChanged;
  final double height;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Row(
      children: [
        for (final option in options)
          Expanded(
            child: InkWell(
              onTap: () => onChanged(option.$2),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: selected == option.$2
                          ? colors.accentInk
                          : colors.border,
                      width: selected == option.$2 ? 2 : 1,
                    ),
                  ),
                ),
                child: SizedBox(
                  height: height,
                  child: Center(
                    child: Text(
                      option.$1,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 12,
                        color: selected == option.$2
                            ? colors.accentInk
                            : colors.textMuted,
                        fontWeight: selected == option.$2
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

const _reportMetaSize = 12.0;

class _SelectedChildCard extends StatelessWidget {
  const _SelectedChildCard({required this.child, required this.text});

  final _ChildSource child;
  final _ReportText text;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: ChildAvatar(id: child.avatar, size: childPortraitSize),
        ),
        const SizedBox(height: AppSpace.s8),
        LayoutBuilder(
          builder: (context, constraints) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: ClipRect(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: ChildGradeChip(
                        label: Copy.of(context).grade(child.grade),
                        fontSize: _reportMetaSize,
                      ),
                    ),
                  ),
                ),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: constraints.maxWidth / 2,
                  ),
                  child: Text(
                    child.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontSize: 18,
                      height: 1.2,
                    ),
                  ),
                ),
                Expanded(
                  child: ClipRect(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: _ReportStreak(label: text.streak(child.streak)),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _ReportStreak extends StatelessWidget {
  const _ReportStreak({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.local_fire_department_rounded,
          size: 14,
          color: AppColors.of(context).warning,
        ),
        const SizedBox(width: 2),
        Text(
          label,
          maxLines: 1,
          softWrap: false,
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(fontSize: _reportMetaSize),
        ),
      ],
    );
  }
}

List<SkillStat> _skills(LearningReport report) {
  final basic = [
    for (final stat in report.operations)
      if (stat.key == 'addition' || stat.key == 'subtraction') stat,
  ];
  if (basic.isNotEmpty) return basic;
  return report.operations;
}

class _ReportBlocks {
  final overview = GlobalKey();
  final chart = GlobalKey();
  final skills = GlobalKey();
  final wrongs = GlobalKey();
  final badges = GlobalKey();
  final empty = GlobalKey();

  List<GlobalKey> get keys => [overview, chart, empty, skills, wrongs, badges];
}

class _ReportBody extends StatelessWidget {
  const _ReportBody({
    required this.blocks,
    required this.child,
    required this.report,
    required this.month,
    required this.metric,
    required this.text,
    required this.onMetric,
    required this.onStart,
    required this.onWrongs,
  });

  final _ReportBlocks blocks;
  final _ChildSource child;
  final LearningReport report;
  final bool month;
  final _Metric metric;
  final _ReportText text;
  final ValueChanged<_Metric> onMetric;
  final void Function(SpeedConfig config, String recordType) onStart;
  final VoidCallback onWrongs;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return ColoredBox(
      color: colors.bg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RepaintBoundary(
            key: blocks.overview,
            child: _OverviewCard(report: report, text: text),
          ),
          if (report.quiet) ...[
            const SizedBox(height: AppSpace.s8),
            RepaintBoundary(
              key: blocks.empty,
              child: _EmptyReport(
                report: report,
                text: text,
                onStart: () => onStart(dailyPractice(child.grade), 'daily'),
              ),
            ),
          ] else ...[
            const SizedBox(height: AppSpace.s8),
            RepaintBoundary(
              key: blocks.chart,
              child: _ChartCard(
                report: report,
                month: month,
                metric: metric,
                text: text,
                onMetric: onMetric,
              ),
            ),
            if (_skills(report).isNotEmpty) ...[
              const SizedBox(height: AppSpace.s8),
              RepaintBoundary(
                key: blocks.skills,
                child: _Section(
                  tight: true,
                  title: text.operations,
                  child: Column(
                    children: [
                      for (final stat in _skills(report))
                        _SkillRow(
                          stat: stat,
                          label: text.skill(stat.key),
                          text: text,
                        ),
                    ],
                  ),
                ),
              ),
            ],
            if (report.topWrongs.isNotEmpty) ...[
              const SizedBox(height: AppSpace.s8),
              RepaintBoundary(
                key: blocks.wrongs,
                child: _Section(
                  tight: true,
                  title: text.wrongs,
                  child: _WrongBlock(
                    report: report,
                    text: text,
                    onWrongs: onWrongs,
                  ),
                ),
              ),
            ],
            if (report.badges.isNotEmpty) ...[
              const SizedBox(height: AppSpace.s8),
              RepaintBoundary(
                key: blocks.badges,
                child: _Section(
                  title: text.badges,
                  child: _Badges(report: report, text: text),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _OverviewCard extends StatelessWidget {
  const _OverviewCard({required this.report, required this.text});

  final LearningReport report;
  final _ReportText text;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final theme = Theme.of(context);
    final sentence = text.suggestion(report);
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _Figure(
                value: '${report.sessions}',
                label: text.sessions,
                fresh: report.previousSessions == 0 && report.sessions > 0,
              ),
              _Figure(
                value: '${report.problems}',
                label: text.problems,
                fresh: report.previousProblems == 0 && report.problems > 0,
              ),
              _Figure(
                value: report.problems == 0 ? '—' : '${report.accuracy}%',
                label: text.accuracy,
                fresh: report.previousProblems == 0 && report.problems > 0,
              ),
            ],
          ),
          if (sentence.isNotEmpty) ...[
            const SizedBox(height: AppSpace.s8),
            DecoratedBox(
              decoration: BoxDecoration(
                color: colors.sky,
                borderRadius: BorderRadius.circular(AppSpace.rMd),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.s8,
                  vertical: AppSpace.s8,
                ),
                child: Text(
                  sentence,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontSize: 14,
                    height: 1.3,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure({
    required this.value,
    required this.label,
    required this.fresh,
  });

  final String value;
  final String label;
  final bool fresh;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Expanded(
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                value,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontSize: 18,
                  height: 1.1,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (fresh) ...[
                const SizedBox(width: 4),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.success,
                    shape: BoxShape.circle,
                  ),
                  child: const SizedBox(width: 8, height: 8),
                ),
              ],
            ],
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(fontSize: 12, height: 1.2),
          ),
        ],
      ),
    );
  }
}

class _ChartCard extends StatelessWidget {
  const _ChartCard({
    required this.report,
    required this.month,
    required this.metric,
    required this.text,
    required this.onMetric,
    this.forExport = false,
  });

  final LearningReport report;
  final bool month;
  final _Metric metric;
  final _ReportText text;
  final ValueChanged<_Metric> onMetric;
  final bool forExport;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final points = [for (final day in report.days) _chartPoint(day, metric)];
    final values = [for (final point in points) point.$1];
    final captions = [for (final point in points) point.$2];
    final metricLabel = switch (metric) {
      _Metric.problems => text.chartProblems,
      _Metric.accuracy => text.chartAccuracy,
      _Metric.time => text.chartTime,
    };
    const chartHeight = 78.0;
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            forExport ? '${text.trend} · $metricLabel' : text.trend,
            style: _cardTitle(context),
          ),
          if (!forExport) ...[
            const SizedBox(height: AppSpace.s4),
            _LineToggle<_Metric>(
              height: 24,
              options: [
                (text.chartProblems, _Metric.problems),
                (text.chartAccuracy, _Metric.accuracy),
                (text.chartTime, _Metric.time),
              ],
              selected: metric,
              onChanged: onMetric,
            ),
          ],
          const SizedBox(height: AppSpace.s4),
          SizedBox(
            height: chartHeight,
            child: values.every((value) => value == null)
                ? Center(
                    child: Text(
                      text.pick('这几天还没有记录', 'Nothing in this period'),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 12,
                        color: colors.textMuted,
                      ),
                    ),
                  )
                : LayoutBuilder(
                    builder: (context, constraints) {
                      final width = forExport
                          ? constraints.maxWidth
                          : maxWidth(constraints.maxWidth, report.days.length);
                      return _TrendPlot(
                        width: width,
                        height: chartHeight,
                        scrollToEnd: !forExport && width > constraints.maxWidth,
                        painter: _LinePainter(
                          values: values,
                          captions: captions,
                          labels: [
                            for (final day in report.days)
                              _tick(day.date, month, text.copy.zh),
                          ],
                          line: colors.accentInk,
                          label: colors.textMuted,
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  double maxWidth(double view, int count) {
    final wanted = count * (month ? 22.0 : 0.0);
    if (!month) return view;
    return wanted < view ? view : wanted;
  }
}

/// Value and the number drawn above the point. Empty days stay blank.
(double?, String?) _chartPoint(DayPoint day, _Metric metric) {
  switch (metric) {
    case _Metric.problems:
      if (day.problems <= 0) return (null, null);
      return (day.problems.toDouble(), '${day.problems}');
    case _Metric.accuracy:
      final rate = day.accuracy;
      if (rate == null) return (null, null);
      return (rate.toDouble(), '$rate%');
    case _Metric.time:
      if (day.problems <= 0) return (null, null);
      final ms = day.averageMs ?? 0;
      return (ms / 1000, _chartClock(ms));
  }
}

String _chartClock(int milliseconds) {
  final total = milliseconds <= 0 ? 0 : (milliseconds / 1000).round();
  final minutes = total ~/ 60;
  final seconds = (total % 60).toString().padLeft(2, '0');
  return '$minutes:$seconds';
}

class _TrendPlot extends StatefulWidget {
  const _TrendPlot({
    required this.width,
    required this.height,
    required this.scrollToEnd,
    required this.painter,
  });

  final double width;
  final double height;
  final bool scrollToEnd;
  final CustomPainter painter;

  @override
  State<_TrendPlot> createState() => _TrendPlotState();
}

class _TrendPlotState extends State<_TrendPlot> {
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _showLatest();
  }

  @override
  void didUpdateWidget(_TrendPlot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.width != widget.width ||
        oldWidget.scrollToEnd != widget.scrollToEnd) {
      _showLatest();
    }
  }

  void _showLatest() {
    if (!widget.scrollToEnd) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      _scroll.jumpTo(_scroll.position.maxScrollExtent);
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final paint = SizedBox(
      width: widget.width,
      height: widget.height,
      child: CustomPaint(
        painter: widget.painter,
        child: const SizedBox.expand(),
      ),
    );
    if (!widget.scrollToEnd) return paint;
    return SingleChildScrollView(
      controller: _scroll,
      scrollDirection: Axis.horizontal,
      child: paint,
    );
  }
}

String _tick(String ymd, bool month, bool zh) {
  final date = parseYmd(ymd);
  if (month) return '${date.day}';
  const weekZh = ['一', '二', '三', '四', '五', '六', '日'];
  const weekEn = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  return zh ? weekZh[date.weekday - 1] : weekEn[date.weekday - 1];
}

class _LinePainter extends CustomPainter {
  const _LinePainter({
    required this.values,
    required this.captions,
    required this.labels,
    required this.line,
    required this.label,
  });

  final List<double?> values;
  final List<String?> captions;
  final List<String> labels;
  final Color line;
  final Color label;

  @override
  void paint(Canvas canvas, Size size) {
    const top = 14.0;
    const bottom = 14.0;
    final plot = size.height - top - bottom;
    final count = values.length;
    if (count == 0) return;
    var peak = 0.0;
    for (final value in values) {
      if (value != null && value > peak) peak = value;
    }
    if (peak <= 0) peak = 1;
    double yOf(double value) => top + plot - (value / peak) * plot;
    double xOf(int index) =>
        count == 1 ? size.width / 2 : (index + 0.5) * size.width / count;

    final axis = Paint()
      ..color = label.withValues(alpha: 0.35)
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(0, top + plot),
      Offset(size.width, top + plot),
      axis,
    );

    final path = Path();
    var started = false;
    final dot = Paint()..color = line;
    final stroke = Paint()
      ..color = line
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final marks = <(Offset, String?)>[];
    for (var i = 0; i < count; i++) {
      final value = values[i];
      if (value == null) {
        started = false;
        continue;
      }
      final point = Offset(xOf(i), yOf(value));
      if (!started) {
        path.moveTo(point.dx, point.dy);
        started = true;
      } else {
        path.lineTo(point.dx, point.dy);
      }
      marks.add((point, i < captions.length ? captions[i] : null));
    }
    canvas.drawPath(path, stroke);
    for (final mark in marks) {
      canvas.drawCircle(mark.$1, 3, dot);
      final caption = mark.$2;
      if (caption != null && caption.isNotEmpty) {
        _paintCaption(canvas, caption, mark.$1, size);
      }
    }

    final style = TextStyle(color: label, fontSize: 9, height: 1);
    for (var i = 0; i < labels.length; i++) {
      if (monthCrowded(count) && i % 2 == 1) continue;
      final painter = TextPainter(
        text: TextSpan(text: labels[i], style: style),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(
        canvas,
        Offset(xOf(i) - painter.width / 2, size.height - painter.height),
      );
    }
  }

  bool monthCrowded(int count) => count > 16;

  void _paintCaption(Canvas canvas, String caption, Offset point, Size size) {
    final painter = TextPainter(
      text: TextSpan(
        text: caption,
        style: TextStyle(color: line, fontSize: 9, height: 1),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final dx = (point.dx - painter.width / 2)
        .clamp(0.0, max(0.0, size.width - painter.width))
        .toDouble();
    final dy = max(0.0, point.dy - painter.height - 4);
    painter.paint(canvas, Offset(dx, dy));
  }

  @override
  bool shouldRepaint(covariant _LinePainter oldDelegate) {
    return oldDelegate.values != values ||
        oldDelegate.captions != captions ||
        oldDelegate.line != line;
  }
}

class _SkillRow extends StatelessWidget {
  const _SkillRow({
    required this.stat,
    required this.label,
    required this.text,
  });

  final SkillStat stat;
  final String label;
  final _ReportText text;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final needs = stat.level == SkillLevel.needsPractice;
    final color = needs ? colors.warning : colors.accentInk;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontSize: 14,
                    height: 1.2,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                text.level(stat.level),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 12,
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppSpace.rPill),
            child: LinearProgressIndicator(
              value: stat.asked == 0 ? 0 : stat.correct / stat.asked,
              minHeight: 4,
              backgroundColor: colors.sunken,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '${stat.accuracy}% · ${text.pace(stat.averageMs)}',
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(fontSize: 12, height: 1.2),
          ),
        ],
      ),
    );
  }
}

class _WrongBlock extends StatelessWidget {
  const _WrongBlock({required this.report, required this.text, this.onWrongs});

  final LearningReport report;
  final _ReportText text;
  final VoidCallback? onWrongs;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final stat in report.topWrongs)
          Padding(
            padding: const EdgeInsets.only(bottom: 2),
            child: Text(
              '${text.skill(stat.key)} · ${stat.asked}',
              style: theme.textTheme.bodyMedium?.copyWith(
                fontSize: 14,
                height: 1.25,
              ),
            ),
          ),
        if (onWrongs != null)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                minimumSize: const Size(0, 28),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                textStyle: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(fontSize: 12),
              ),
              onPressed: onWrongs,
              child: Text(text.viewWrongs),
            ),
          ),
      ],
    );
  }
}

class _Badges extends StatelessWidget {
  const _Badges({required this.report, required this.text});

  final LearningReport report;
  final _ReportText text;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Wrap(
      spacing: AppSpace.s4,
      runSpacing: AppSpace.s4,
      children: [
        for (final badge in report.badges)
          DecoratedBox(
            decoration: BoxDecoration(
              color: colors.butter,
              borderRadius: BorderRadius.circular(AppSpace.rPill),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.s8,
                vertical: AppSpace.s4,
              ),
              child: Text(
                text.badge(badge),
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(fontSize: 12),
              ),
            ),
          ),
      ],
    );
  }
}

class _EmptyReport extends StatelessWidget {
  const _EmptyReport({
    required this.report,
    required this.text,
    required this.onStart,
  });

  final LearningReport report;
  final _ReportText text;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final last = text.lastLine(report);
    return _Card(
      child: Column(
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: colors.sky,
              shape: BoxShape.circle,
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppSpace.s12),
              child: Icon(
                Icons.auto_stories_outlined,
                color: colors.accentInk,
                size: 28,
              ),
            ),
          ),
          const SizedBox(height: AppSpace.s8),
          Text(
            text.emptyTitle,
            textAlign: TextAlign.center,
            style: _cardTitle(context),
          ),
          const SizedBox(height: AppSpace.s8),
          Text(
            text.emptyBody,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontSize: 14,
              height: 1.3,
              color: colors.textMuted,
            ),
          ),
          if (last.isNotEmpty) ...[
            const SizedBox(height: AppSpace.s4),
            Text(
              last,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(fontSize: 12),
            ),
          ],
          const SizedBox(height: AppSpace.s12),
          AppButton(label: text.startPractice, onPressed: onStart),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.child,
    this.tight = false,
  });

  final String title;
  final Widget child;
  final bool tight;

  @override
  Widget build(BuildContext context) {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: _cardTitle(context)),
          SizedBox(height: tight ? AppSpace.s4 : AppSpace.s8),
          child,
        ],
      ),
    );
  }
}

TextStyle? _cardTitle(BuildContext context) {
  return Theme.of(context).textTheme.titleMedium?.copyWith(
    fontSize: 14,
    height: 1.25,
    fontWeight: FontWeight.w600,
  );
}

class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppSpace.rLg),
        border: Border.all(color: colors.border),
        boxShadow: colors.cardShadow,
      ),
      child: Padding(padding: const EdgeInsets.all(AppSpace.s12), child: child),
    );
  }
}
