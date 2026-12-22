import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:printing/printing.dart';

import '../app/providers.dart';
import '../app/session.dart';
import '../app/theme.dart';
import '../domain/core.dart';
import '../domain/error_question.dart';
import '../domain/mistake_review.dart';
import '../export/pdfs.dart';
import '../l10n/copy.dart';
import '../ui/avatars.dart';
import '../ui/kit.dart';
import '../ui/membership.dart';
import '../ui/pinned_child_header.dart';

const _correctFill = Color(0xFFE5F6EC);
const _correctInk = Color(0xFF2C6B48);
const _wrongFill = Color(0xFFFDECEA);
const _wrongInk = Color(0xFFA56A64);

/// Parent view of a child's missed problems.
class ErrorCollectionPage extends ConsumerStatefulWidget {
  const ErrorCollectionPage({super.key});

  @override
  ConsumerState<ErrorCollectionPage> createState() =>
      _ErrorCollectionPageState();
}

class _ErrorCollectionPageState extends ConsumerState<ErrorCollectionPage> {
  ErrorRange _range = ErrorRange.week;
  ErrorStatus _status = ErrorStatus.all;
  String? _childId;
  List<WrongItem> _rows = const [];
  List<Learner> _children = const [];
  var _loading = true;
  var _exporting = false;
  var _batch = false;
  final _picked = <String>{};

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  Future<void> _load() async {
    final app = ref.read(appProvider);
    final id = _childId ?? app.activeLearnerId ?? _firstChild(app);
    if (id == null) {
      if (mounted) {
        setState(() {
          _rows = const [];
          _loading = false;
        });
      }
      return;
    }
    _childId = id;
    try {
      final rows = await app.familyWrongs(id);
      final children = await app.familyLearners();
      if (!mounted) return;
      setState(() {
        _rows = rows;
        _children = children;
        _loading = false;
        _picked.removeWhere((item) => rows.every((row) => row.id != item));
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  String? _firstChild(AppController app) {
    if (_children.isNotEmpty) return _children.first.id;
    if (app.learners.isEmpty) return null;
    return app.learners.first.id;
  }

  List<ErrorQuestion> _visible(AppController app) {
    final id = _childId;
    final name = _childName(app, id);
    final now = app.clock.now();
    return [
      for (final row in _rows)
        if (errorInRange(row.createdAt, now, _range) &&
            errorMatchesStatus(row.reviewedOk, _status))
          ErrorQuestion.fromWrong(row, name),
    ];
  }

  Future<void> _mark(List<WrongItem> items, {bool reviewed = true}) async {
    if (items.isEmpty) return;
    final ids = items.map((item) => item.id).toSet();
    final now = DateTime.now().toUtc();
    if (mounted) {
      setState(() {
        _rows = [
          for (final row in _rows)
            if (ids.contains(row.id))
              row.copyWith(reviewedOk: reviewed, updatedAt: now)
            else
              row,
        ];
        _batch = false;
        _picked.clear();
      });
    }
    await ref.read(appProvider).markWrongsMastered(items, reviewed: reviewed);
    await _load();
  }

  Future<void> _deleteNow(List<WrongItem> items) async {
    if (items.isEmpty) return;
    final ids = items.map((item) => item.id).toSet();
    if (mounted) {
      setState(() {
        _rows = [
          for (final row in _rows)
            if (!ids.contains(row.id)) row,
        ];
        _picked.removeWhere(ids.contains);
      });
    }
    await ref.read(appProvider).deleteWrongs(items);
    await _load();
  }

  Future<void> _remove(List<WrongItem> items) async {
    if (items.isEmpty || !mounted) return;
    final t = Copy.of(context);
    final one = items.length == 1;
    final yes = await _confirm(
      context,
      title: one ? t.deleteWrongAsk : t.deleteWrongsAsk,
      body: one
          ? items.first.prompt
          : t.pick('${items.length} 题', '${items.length} problems'),
      confirm: t.deleteThisWrong,
    );
    if (!yes) return;
    await ref.read(appProvider).deleteWrongs(items);
    if (mounted) {
      setState(() {
        _batch = false;
        _picked.clear();
      });
    }
    await _load();
  }

  Future<void> _exportPdf(List<ErrorQuestion> questions) async {
    if (_exporting || questions.isEmpty || !mounted) return;
    final t = Copy.of(context);
    final locale = WorksheetLocale(
      languageCode: t.language,
      countryCode: View.of(context).platformDispatcher.locale.countryCode,
    );
    setState(() => _exporting = true);
    try {
      final regular = await rootBundle.load(
        'assets/fonts/SourceSans3-Regular.ttf',
      );
      final bold = await rootBundle.load(
        'assets/fonts/SourceSans3-Semibold.ttf',
      );
      final cjk = await rootBundle.load('assets/fonts/NotoSansSC-Regular.ttf');
      final issued = DateTime.now();
      final bytes = await buildMistakePdf(
        questions: questions,
        locale: locale,
        issuedOn: issued,
        regular: regular,
        bold: bold,
        cjk: cjk,
      );
      if (!mounted) return;
      await Printing.layoutPdf(
        onLayout: (_) async => bytes,
        name: worksheetFileName(issued),
        dynamicLayout: false,
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(t.exportPdfFailed)));
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _redo(List<ErrorQuestion> questions) async {
    if (questions.isEmpty || !mounted) return;
    final app = ref.read(appProvider);
    final t = Copy.of(context);
    if (!app.errorTrainingOpen) {
      if (app.settings.signedIn && app.playBilling) {
        await promptMembershipUpgrade(context, t.redoNeedsMembership);
      } else {
        await showAdaptiveDialog<void>(
          context: context,
          builder: (context) => AlertDialog.adaptive(
            title: Text(t.wrongProblems),
            content: Text(t.wrongPracticeSignIn),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(t.close),
              ),
            ],
          ),
        );
      }
      return;
    }
    final id = _childId;
    if (id != null && app.activeLearnerId != id) {
      await app.enterChild(id);
    }
    final wanted = questions.map((item) => item.id).toSet();
    final rows = _rows.where((row) => wanted.contains(row.id)).toList();
    if (rows.isEmpty) return;
    await ref.read(practiceProvider).startRepairSet(rows);
    if (!mounted) return;
    final view = ref.read(practiceProvider).view;
    if (view == null) return;
    context.go('/practice/${view.trickId}/${view.phase}');
  }

  @override
  Widget build(BuildContext context) {
    final app = ref.watch(appProvider);
    final t = Copy.of(context);
    final colors = AppColors.of(context);
    final questions = _visible(app);
    final learner = _learner(app);
    final childName = learner?.displayName ?? _childName(app, _childId);
    final mastered = questions.where((item) => item.isMastered).length;
    final rate = questions.isEmpty
        ? 0
        : ((mastered * 100) / questions.length).round();
    final groups = <String, List<ErrorQuestion>>{};
    for (final item in questions) {
      groups
          .putIfAbsent(formatYmd(item.practiceTime.toLocal()), () => [])
          .add(item);
    }
    final days = groups.keys.toList()..sort((a, b) => b.compareTo(a));
    final overview = ErrorOverviewCard(
      avatarId: learner?.avatar ?? 'sunny',
      name: childName,
      gradeLabel: learner == null ? '' : t.grade(learner.grade),
      fixed: mastered,
      total: questions.length,
      rate: rate,
    );
    void goHome() => context.go('/child');
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        goHome();
      },
      child: PageFrame(
        title: t.wrongProblems,
        showTitle: true,
        leading: IconButton(
          tooltip: t.back,
          onPressed: goHome,
          icon: const Icon(Icons.arrow_back),
        ),
        actions: [
          IconButton(
            tooltip: t.exportPdf,
            onPressed: _loading || _exporting || questions.isEmpty
                ? null
                : () => _exportPdf(questions),
            icon: const Icon(Icons.picture_as_pdf_outlined),
          ),
          IconButton(
            tooltip: t.filterTitle,
            onPressed: _loading
                ? null
                : () async {
                    final next = await showErrorFilterDialog(
                      context: context,
                      range: _range,
                      status: _status,
                    );
                    if (next == null || !mounted) return;
                    setState(() {
                      _range = next.range;
                      _status = next.status;
                      _loading = true;
                      _picked.clear();
                    });
                    await _load();
                  },
            icon: const Icon(Icons.filter_list),
          ),
        ],
        bottom: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: _batch
              ? Row(
                  children: [
                    Expanded(
                      child: AppButton(
                        label: t.batchDone,
                        secondary: true,
                        onPressed: () => setState(() {
                          _batch = false;
                          _picked.clear();
                        }),
                      ),
                    ),
                    const SizedBox(width: AppSpace.s12),
                    Expanded(
                      child: AppButton(
                        label: t.markMastered,
                        maxLines: 1,
                        onPressed: _picked.isEmpty
                            ? null
                            : () => _mark(_selectedRows()),
                      ),
                    ),
                    const SizedBox(width: AppSpace.s12),
                    Expanded(
                      child: AppButton(
                        label: t.pick('删除', 'Delete'),
                        destructive: true,
                        onPressed: _picked.isEmpty
                            ? null
                            : () => _remove(_selectedRows()),
                      ),
                    ),
                  ],
                )
              : Row(
                  children: [
                    Expanded(
                      child: _MistakeActionButton(
                        label: t.batchManage,
                        filled: false,
                        onPressed: questions.isEmpty
                            ? null
                            : () => setState(() => _batch = true),
                      ),
                    ),
                    const SizedBox(width: AppSpace.s12),
                    Expanded(
                      child: _MistakeActionButton(
                        label: t.redoAll,
                        filled: true,
                        onPressed: questions.isEmpty
                            ? null
                            : () => _redo(questions),
                      ),
                    ),
                  ],
                ),
        ),
        scroll: _loading,
        body: _loading
            ? const SkeletonBlock()
            : questions.isEmpty
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  overview,
                  Expanded(child: _ErrorEmpty(label: t.errorEmpty)),
                ],
              )
            : PinnedChildHeader(
                fold: false,
                header: (_) => overview,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < days.length; i++) ...[
                      _ErrorDayCard(
                        label: _dayLabel(days[i], app.clock.today, t),
                        count: groups[days[i]]!.length,
                        bar: _dayBar(i, colors),
                        children: [
                          for (final item in groups[days[i]]!)
                            _ErrorTile(
                              item: item,
                              batch: _batch,
                              picked: _picked.contains(item.id),
                              onPick: () => setState(() {
                                if (!_picked.add(item.id)) {
                                  _picked.remove(item.id);
                                }
                              }),
                              onCorrect: () => _mark(
                                _rowsOf([item.id]),
                                reviewed: !item.isMastered,
                              ),
                              onDelete: () => _deleteNow(_rowsOf([item.id])),
                              onOpen: () => showErrorItemDetailDialog(
                                context: context,
                                item: item,
                                onMastered: item.isMastered
                                    ? null
                                    : () => _mark(_rowsOf([item.id])),
                              ),
                              onMenu: () => _menu(item),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpace.s16),
                    ],
                  ],
                ),
              ),
      ),
    );
  }

  Learner? _learner(AppController app) {
    final id = _childId;
    for (final learner in _children) {
      if (learner.id == id) return learner;
    }
    return app.learnerById(id);
  }

  String _childName(AppController app, String? id) {
    for (final learner in _children) {
      if (learner.id == id) return learner.displayName;
    }
    return app.learnerById(id)?.displayName ?? Copy.of(context).learnerStem;
  }

  List<WrongItem> _selectedRows() => _rowsOf(_picked);

  List<WrongItem> _rowsOf(Iterable<String> ids) {
    final wanted = ids.toSet();
    return _rows.where((row) => wanted.contains(row.id)).toList();
  }

  Future<void> _menu(ErrorQuestion item) async {
    final t = Copy.of(context);
    final action = await _sheet(
      context,
      mastered: item.isMastered,
      mark: t.markMastered,
      remove: t.deleteThisWrong,
      cancel: t.cancel,
    );
    if (action == 'mark') await _mark(_rowsOf([item.id]));
    if (action == 'delete') await _remove(_rowsOf([item.id]));
  }
}

/// Learner portrait and the two mistake totals. Matches the home card:
/// cream page, white surface, large radius, no drop shadow.
class ErrorOverviewCard extends StatelessWidget {
  const ErrorOverviewCard({
    super.key,
    required this.avatarId,
    required this.name,
    required this.gradeLabel,
    required this.fixed,
    required this.total,
    required this.rate,
  });

  final String avatarId;
  final String name;
  final String gradeLabel;
  final int fixed;
  final int total;
  final int rate;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final t = Copy.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppSpace.rLg),
        border: Border.all(color: colors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.s16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                ChildAvatar(id: avatarId, size: 56),
                const SizedBox(width: AppSpace.s12),
                Flexible(
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (gradeLabel.isNotEmpty) ...[
                  const SizedBox(width: AppSpace.s8),
                  ChildGradeChip(label: gradeLabel),
                ],
              ],
            ),
            const SizedBox(height: AppSpace.s16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _MistakeStat(
                    icon: Icons.fact_check_outlined,
                    label: t.pick('已修正/总错题', 'Corrected / Total'),
                    value: '$fixed / $total',
                  ),
                ),
                Expanded(
                  child: _MistakeStat(
                    icon: Icons.track_changes_outlined,
                    label: t.pick('修复正确率', 'Accuracy Rate'),
                    value: '$rate%',
                    alignEnd: true,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MistakeStat extends StatelessWidget {
  const _MistakeStat({
    required this.icon,
    required this.label,
    required this.value,
    this.alignEnd = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final theme = Theme.of(context);
    final cross = alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start;
    return Align(
      alignment: alignEnd ? Alignment.centerRight : Alignment.centerLeft,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: colors.text),
          const SizedBox(width: AppSpace.s8),
          Column(
            crossAxisAlignment: cross,
            children: [
              Text(
                label,
                maxLines: 2,
                textAlign: alignEnd ? TextAlign.end : TextAlign.start,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontSize: 12,
                  height: 1.3,
                  fontWeight: FontWeight.w600,
                  color: colors.text,
                ),
              ),
              const SizedBox(height: AppSpace.s4),
              Text(
                value,
                maxLines: 1,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontSize: 22,
                  height: 1.2,
                  fontWeight: FontWeight.w700,
                  color: colors.success,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ErrorEmpty extends StatelessWidget {
  const _ErrorEmpty({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.celebration_outlined, size: 64, color: colors.accent),
            const SizedBox(height: AppSpace.s16),
            Text(
              label,
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(height: 1.5, color: colors.text),
            ),
          ],
        ),
      ),
    );
  }
}

class _MistakeActionButton extends StatelessWidget {
  const _MistakeActionButton({
    required this.label,
    required this.filled,
    required this.onPressed,
  });

  final String label;
  final bool filled;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final enabled = onPressed != null;
    final background = enabled
        ? (filled ? colors.accent : colors.surface)
        : colors.textMuted.withValues(alpha: 0.18);
    final foreground = enabled
        ? (filled ? colors.onAccent : colors.text)
        : colors.textMuted.withValues(alpha: 0.55);
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(AppSpace.minTarget),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        backgroundColor: background,
        foregroundColor: foreground,
        disabledBackgroundColor: background,
        disabledForegroundColor: foreground,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpace.rPill),
          side: BorderSide(
            color: enabled && !filled ? colors.border : Colors.transparent,
          ),
        ),
        textStyle: Theme.of(
          context,
        ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
      child: Text(label),
    );
  }
}

Color _dayBar(int index, AppColors colors) {
  return switch (index % 4) {
    0 => colors.peach,
    1 => colors.sky,
    2 => colors.butter,
    _ => colors.accent,
  };
}

class _ErrorDayCard extends StatelessWidget {
  const _ErrorDayCard({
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
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(color: colors.border),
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
              child: ErrorDayHeader(label: label, count: count),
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

class _ErrorTile extends StatelessWidget {
  const _ErrorTile({
    required this.item,
    required this.batch,
    required this.picked,
    required this.onPick,
    required this.onOpen,
    required this.onMenu,
    required this.onCorrect,
    required this.onDelete,
  });

  final ErrorQuestion item;
  final bool batch;
  final bool picked;
  final VoidCallback onPick;
  final VoidCallback onOpen;
  final VoidCallback onMenu;
  final VoidCallback onCorrect;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final t = Copy.of(context);
    return MistakeSwipeActions(
      enabled: !batch,
      statusLabel: item.isMastered ? t.swipeReopen : t.swipeCorrect,
      onCorrect: onCorrect,
      onDelete: onDelete,
      onTap: batch ? onPick : onOpen,
      onLongPress: batch ? null : onMenu,
      child: Opacity(
        opacity: item.isMastered ? 0.55 : 1,
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.s16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (batch)
                Padding(
                  padding: const EdgeInsets.only(right: 8, top: 2),
                  child: Icon(
                    picked ? Icons.check_circle : Icons.circle_outlined,
                    color: picked ? colors.accentInk : colors.textMuted,
                  ),
                ),
              Expanded(
                child: ErrorMissCard(
                  question: item.question,
                  wrong: item.userAnswer,
                  correct: item.rightAnswer,
                  fixed: item.isMastered,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Slides a mistake row left to reveal Correct and Delete.
class MistakeSwipeActions extends StatefulWidget {
  const MistakeSwipeActions({
    super.key,
    required this.child,
    required this.statusLabel,
    required this.onCorrect,
    required this.onDelete,
    this.onTap,
    this.onLongPress,
    this.enabled = true,
  });

  final Widget child;
  final String statusLabel;
  final VoidCallback onCorrect;
  final VoidCallback onDelete;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool enabled;

  @override
  State<MistakeSwipeActions> createState() => _MistakeSwipeActionsState();
}

class _MistakeSwipeActionsState extends State<MistakeSwipeActions>
    with SingleTickerProviderStateMixin {
  static const _buttonWidth = 96.0;
  static const _openWidth = _buttonWidth * 2 + 24;

  late final AnimationController _motion;

  @override
  void initState() {
    super.initState();
    _motion = AnimationController(
      vsync: this,
      lowerBound: 0,
      upperBound: _openWidth,
      duration: const Duration(milliseconds: 220),
    )..addListener(() => setState(() {}));
  }

  @override
  void didUpdateWidget(MistakeSwipeActions oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled && _motion.value > 0) {
      _motion.animateTo(0, curve: Curves.easeOutCubic);
    }
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  void _move(DragUpdateDetails details) {
    if (!widget.enabled) return;
    final next = (_motion.value - details.delta.dx).clamp(0.0, _openWidth);
    _motion.value = next;
  }

  void _end(DragEndDetails details) {
    if (!widget.enabled) return;
    final velocity = details.primaryVelocity ?? 0;
    final open =
        velocity < -700 || (velocity <= 0 && _motion.value > _openWidth * 0.4);
    final reduce = MediaQuery.disableAnimationsOf(context);
    _motion.animateTo(
      open ? _openWidth : 0,
      curve: Curves.easeOutCubic,
      duration: reduce ? Duration.zero : const Duration(milliseconds: 220),
    );
  }

  void _tap() {
    if (_motion.value > 0) {
      _motion.animateTo(0, curve: Curves.easeOutCubic);
      return;
    }
    widget.onTap?.call();
  }

  Future<void> _run(VoidCallback action) async {
    await _motion.animateTo(0, curve: Curves.easeOutCubic);
    action();
  }

  @override
  Widget build(BuildContext context) {
    final t = Copy.of(context);
    final colors = AppColors.of(context);
    final markingFixed = widget.statusLabel != t.swipeReopen;
    return ClipRect(
      child: Stack(
        children: [
          Positioned.fill(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                _SwipeAction(
                  label: widget.statusLabel,
                  fill: markingFixed ? _correctFill : const Color(0xFFF3E6D4),
                  ink: markingFixed ? _correctInk : colors.text,
                  onPressed: () => _run(widget.onCorrect),
                ),
                const SizedBox(width: 8),
                _SwipeAction(
                  label: t.swipeDelete,
                  fill: const Color(0xFFF8E4DF),
                  ink: _wrongInk,
                  onPressed: () => _run(widget.onDelete),
                ),
                const SizedBox(width: 8),
              ],
            ),
          ),
          Transform.translate(
            offset: Offset(-_motion.value, 0),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onHorizontalDragUpdate: widget.enabled ? _move : null,
              onHorizontalDragEnd: widget.enabled ? _end : null,
              onTap: _tap,
              onLongPress: widget.onLongPress,
              child: ColoredBox(color: colors.surface, child: widget.child),
            ),
          ),
        ],
      ),
    );
  }
}

class _SwipeAction extends StatelessWidget {
  const _SwipeAction({
    required this.label,
    required this.fill,
    required this.ink,
    required this.onPressed,
  });

  final String label;
  final Color fill;
  final Color ink;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: SizedBox(
        width: _MistakeSwipeActionsState._buttonWidth,
        child: Material(
          color: fill,
          borderRadius: BorderRadius.circular(AppSpace.rSm),
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(AppSpace.rSm),
            child: Center(
              child: Text(
                label,
                maxLines: 1,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: ink,
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Mistake status and time-range filter.
class ErrorFilterDialog extends StatefulWidget {
  const ErrorFilterDialog({
    super.key,
    required this.range,
    required this.status,
  });

  final ErrorRange range;
  final ErrorStatus status;

  @override
  State<ErrorFilterDialog> createState() => _ErrorFilterDialogState();
}

class _ErrorFilterDialogState extends State<ErrorFilterDialog> {
  late ErrorRange _range = widget.range;
  late ErrorStatus _status = widget.status;

  @override
  Widget build(BuildContext context) {
    final t = Copy.of(context);
    final colors = AppColors.of(context);
    final cupertino = _ios(context);
    final choice = (range: _range, status: _status);
    return AlertDialog.adaptive(
      backgroundColor: colors.surface,
      surfaceTintColor: Colors.transparent,
      title: Text(t.filterTitle),
      content: SingleChildScrollView(
        child: Material(
          type: MaterialType.transparency,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                t.errorStatus,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              RadioGroup<ErrorStatus>(
                groupValue: _status,
                onChanged: (value) {
                  if (value != null) setState(() => _status = value);
                },
                child: Column(
                  children: [
                    for (final status in ErrorStatus.values)
                      RadioListTile<ErrorStatus>(
                        value: status,
                        contentPadding: EdgeInsets.zero,
                        title: Text(_statusLabel(status, t)),
                      ),
                  ],
                ),
              ),
              Text(t.errorTime, style: Theme.of(context).textTheme.titleSmall),
              RadioGroup<ErrorRange>(
                groupValue: _range,
                onChanged: (value) {
                  if (value != null) setState(() => _range = value);
                },
                child: Column(
                  children: [
                    for (final range in ErrorRange.values)
                      RadioListTile<ErrorRange>(
                        value: range,
                        contentPadding: EdgeInsets.zero,
                        title: Text(_rangeLabel(range, t)),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        if (cupertino) ...[
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(context),
            child: Text(t.cancel),
          ),
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(context, choice),
            child: Text(t.pick('确定', 'Apply')),
          ),
        ] else ...[
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(t.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, choice),
            child: Text(t.pick('确定', 'Apply')),
          ),
        ],
      ],
    );
  }
}

Future<({ErrorRange range, ErrorStatus status})?> showErrorFilterDialog({
  required BuildContext context,
  required ErrorRange range,
  required ErrorStatus status,
}) {
  return showAdaptiveDialog<({ErrorRange range, ErrorStatus status})>(
    context: context,
    builder: (context) => ErrorFilterDialog(range: range, status: status),
  );
}

/// A larger look at one mistake, with a short way to count to the answer.
class ErrorItemDetailDialog extends StatelessWidget {
  const ErrorItemDetailDialog({
    super.key,
    required this.item,
    required this.onMastered,
  });

  final ErrorQuestion item;
  final VoidCallback? onMastered;

  @override
  Widget build(BuildContext context) {
    final t = Copy.of(context);
    final colors = AppColors.of(context);
    final review = mistakeReview(
      item.question,
      item.rightAnswer,
      language: t.language,
    );
    final title = Theme.of(context).textTheme.titleMedium?.copyWith(
      fontWeight: FontWeight.w600,
      fontFeatures: const [],
    );
    final equation = Theme.of(context).textTheme.headlineSmall;
    final step = Theme.of(
      context,
    ).textTheme.bodyMedium?.copyWith(height: 1.5, fontFeatures: const []);
    return Dialog(
      elevation: 0,
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 420,
          maxHeight: MediaQuery.sizeOf(context).height * 0.86,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(28),
            boxShadow: colors.cardShadow,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  t.wrongAnswerReview,
                  textAlign: TextAlign.center,
                  style: title,
                ),
                const SizedBox(height: AppSpace.s16),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: MathText(text: review.equation, style: equation),
                ),
                const SizedBox(height: AppSpace.s16),
                _AnswerBlock(
                  fill: _wrongFill,
                  ink: _wrongInk,
                  label: t.yourAnswerTitle,
                  value: item.userAnswer,
                ),
                const SizedBox(height: AppSpace.s12),
                _AnswerBlock(
                  fill: _correctFill,
                  ink: _correctInk,
                  label: t.correctAnswerTitle,
                  value: item.rightAnswer,
                ),
                const SizedBox(height: AppSpace.s12),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.sunken,
                    borderRadius: BorderRadius.circular(AppSpace.rMd),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpace.s16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (var i = 0; i < review.steps.length; i++) ...[
                          if (i > 0) const SizedBox(height: AppSpace.s8),
                          Text(review.steps[i], style: step),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpace.s16),
                Row(
                  children: [
                    Expanded(
                      child: _ReviewAction(
                        label: t.close,
                        filled: false,
                        onPressed: () => Navigator.pop(context),
                      ),
                    ),
                    if (onMastered != null) ...[
                      const SizedBox(width: AppSpace.s12),
                      Expanded(
                        child: _ReviewAction(
                          label: t.markMasteredAction,
                          filled: true,
                          onPressed: () {
                            Navigator.pop(context);
                            onMastered!();
                          },
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AnswerBlock extends StatelessWidget {
  const _AnswerBlock({
    required this.fill,
    required this.ink,
    required this.label,
    required this.value,
  });

  final Color fill;
  final Color ink;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final caption = Theme.of(context).textTheme.labelSmall?.copyWith(
      color: colors.textMuted,
      fontWeight: FontWeight.w600,
      fontFeatures: const [],
    );
    final number = Theme.of(
      context,
    ).textTheme.titleMedium?.copyWith(color: ink, fontWeight: FontWeight.w700);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(AppSpace.rMd),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          children: [
            Text(label, textAlign: TextAlign.center, style: caption),
            const SizedBox(height: 4),
            MathText(text: value, style: number),
          ],
        ),
      ),
    );
  }
}

class _ReviewAction extends StatelessWidget {
  const _ReviewAction({
    required this.label,
    required this.filled,
    required this.onPressed,
  });

  final String label;
  final bool filled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(AppSpace.minTarget),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        backgroundColor: filled ? colors.accent : colors.surface,
        foregroundColor: filled ? colors.onAccent : colors.text,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpace.rLg),
          side: BorderSide(color: filled ? Colors.transparent : colors.border),
        ),
        textStyle: Theme.of(context).textTheme.bodyMedium?.copyWith(
          fontWeight: FontWeight.w600,
          fontFeatures: const [],
        ),
      ),
      child: Text(
        label,
        textAlign: TextAlign.center,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

Future<void> showErrorItemDetailDialog({
  required BuildContext context,
  required ErrorQuestion item,
  required VoidCallback? onMastered,
}) {
  return showAdaptiveDialog<void>(
    context: context,
    builder: (context) =>
        ErrorItemDetailDialog(item: item, onMastered: onMastered),
  );
}

Future<bool> _confirm(
  BuildContext context, {
  required String title,
  required String body,
  required String confirm,
}) async {
  final t = Copy.of(context);
  final cupertino = _ios(context);
  final yes = await showAdaptiveDialog<bool>(
    context: context,
    builder: (context) => AlertDialog.adaptive(
      title: Text(title),
      content: Text(body),
      actions: [
        if (cupertino) ...[
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(context, false),
            child: Text(t.cancel),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.pop(context, true),
            child: Text(confirm),
          ),
        ] else ...[
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(t.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(confirm),
          ),
        ],
      ],
    ),
  );
  return yes ?? false;
}

Future<String?> _sheet(
  BuildContext context, {
  required bool mastered,
  required String mark,
  required String remove,
  required String cancel,
}) {
  if (_ios(context)) {
    return showCupertinoModalPopup<String>(
      context: context,
      builder: (context) => CupertinoActionSheet(
        actions: [
          if (!mastered)
            CupertinoActionSheetAction(
              onPressed: () => Navigator.pop(context, 'mark'),
              child: Text(mark),
            ),
          CupertinoActionSheetAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.pop(context, 'delete'),
            child: Text(remove),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(context),
          child: Text(cancel),
        ),
      ),
    );
  }
  return showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!mastered)
            ListTile(
              title: Text(mark),
              onTap: () => Navigator.pop(context, 'mark'),
            ),
          ListTile(
            title: Text(remove),
            onTap: () => Navigator.pop(context, 'delete'),
          ),
        ],
      ),
    ),
  );
}

bool _ios(BuildContext context) {
  final platform = Theme.of(context).platform;
  return platform == TargetPlatform.iOS || platform == TargetPlatform.macOS;
}

String _statusLabel(ErrorStatus status, Copy t) {
  return switch (status) {
    ErrorStatus.open => t.openTag,
    ErrorStatus.corrected => t.correctedTag,
    ErrorStatus.all => t.allTime,
  };
}

String _rangeLabel(ErrorRange range, Copy t) {
  return switch (range) {
    ErrorRange.week => t.last7Days,
    ErrorRange.month => t.last30Days,
  };
}

String _dayLabel(String ymd, String today, Copy t) {
  if (ymd == today) return t.pick('今天', 'Today');
  final yesterday = formatYmd(
    parseYmd(today).subtract(const Duration(days: 1)),
  );
  if (ymd == yesterday) return t.pick('昨天', 'Yesterday');
  final date = parseYmd(ymd);
  return t.pick('${date.month}月${date.day}日', '${date.month}/${date.day}');
}

class ErrorDayHeader extends StatelessWidget {
  const ErrorDayHeader({super.key, required this.label, required this.count});

  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    final t = Copy.of(context);
    final colors = AppColors.of(context);
    final style = Theme.of(context).textTheme.titleMedium;
    return Row(
      children: [
        Expanded(child: Text(label, style: style)),
        Text(
          t.pick('$count 题', '$count'),
          style: style?.copyWith(color: colors.textMuted),
        ),
      ],
    );
  }
}

class ErrorMissCard extends StatelessWidget {
  const ErrorMissCard({
    super.key,
    required this.question,
    required this.wrong,
    required this.correct,
    required this.fixed,
  });

  final String question;
  final String wrong;
  final String correct;
  final bool fixed;

  @override
  Widget build(BuildContext context) {
    final t = Copy.of(context);
    final sep = t.zh ? '：' : ': ';
    final line = Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.4);
    final status = fixed ? t.correctedTag : t.openTag;
    final mark = fixed ? Icons.check_rounded : Icons.close_rounded;
    final markInk = fixed ? _correctInk : _wrongInk;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: FilledProblemText(
                question: question,
                result: wrong,
                style: line,
              ),
            ),
            const SizedBox(width: AppSpace.s12),
            Semantics(
              label: status,
              child: Icon(mark, size: 22, color: markInk),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.s8),
        Row(
          children: [
            Text('${t.pick('正确值', 'Correct')}$sep', style: line),
            Flexible(
              child: MathText(text: correct, style: line),
            ),
          ],
        ),
      ],
    );
  }
}
