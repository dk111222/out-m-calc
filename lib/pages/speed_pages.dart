import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:printing/printing.dart';

import '../app/providers.dart';
import '../app/theme.dart';
import '../domain/core.dart';
import '../domain/machines.dart';
import '../export/pdfs.dart';
import '../l10n/copy.dart';
import '../ui/kit.dart';
import 'speed_form.dart';

class SpeedSetupPage extends ConsumerStatefulWidget {
  const SpeedSetupPage({super.key});

  @override
  ConsumerState<SpeedSetupPage> createState() => _SpeedSetupPageState();
}

class _SpeedSetupPageState extends ConsumerState<SpeedSetupPage> {
  SpeedConfig? _config;

  @override
  Widget build(BuildContext context) {
    final app = ref.watch(appProvider);
    final learner = app.active;
    _config ??= learner == null
        ? speedDefault('1')
        : app.speedConfigFor(learner);
    final config = _config!;
    final t = Copy.of(context);
    return PageFrame(
      title: t.speedDrill,
      banner: app.banner,
      leading: IconButton(
        tooltip: t.back,
        onPressed: () => context.go('/child'),
        icon: const Icon(Icons.arrow_back),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            t.pick(
              '选择运算和数字大小。这一轮记下总用时。',
              'Choose the operation and the size of the numbers. The round records total time.',
            ),
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpace.s16),
          SpeedForm(
            level: learner?.grade ?? '1',
            config: config,
            onChanged: (value) {
              setState(() => _config = value);
              final id = learner?.id;
              if (id != null) {
                ref.read(appProvider).rememberSpeedConfig(id, value);
              }
            },
          ),
          const SizedBox(height: AppSpace.s16),
          AppButton(
            label: Copy.of(context).pick('开始', 'Start'),
            onPressed: learner == null
                ? null
                : () async {
                    await ref.read(speedProvider).start(config);
                    if (context.mounted) context.go('/speed/run');
                  },
          ),
        ],
      ),
    );
  }
}

class SpeedRunPage extends ConsumerStatefulWidget {
  const SpeedRunPage({super.key});

  @override
  ConsumerState<SpeedRunPage> createState() => _SpeedRunPageState();
}

class _SpeedRunPageState extends ConsumerState<SpeedRunPage>
    with WidgetsBindingObserver {
  DateTime? _hidden;
  var _exporting = false;
  var _pauseDialog = false;

  String _roundTitle(SpeedView view, Copy t) {
    final daily =
        view.recordType == 'daily' ||
        (view.recordType.isEmpty && isDailyPractice(view.config, view.grade));
    return daily ? t.dailyPractice : t.speedDrill;
  }

  Future<void> _exportPdf(SpeedView view) async {
    if (_exporting || view.items.isEmpty || !mounted) return;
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
      final bytes = await buildPracticePdf(
        title: _roundTitle(view, t),
        prompts: [for (final item in view.items) item.prompt],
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

  Widget _pdfButton(SpeedView view) {
    return IconButton(
      tooltip: Copy.of(context).exportPdf,
      onPressed: _exporting || view.items.isEmpty
          ? null
          : () => _exportPdf(view),
      icon: const Icon(Icons.picture_as_pdf_outlined),
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The system print sheet pauses this activity. That is not the child
    // leaving the round, so it must not stop the clock or show 已暂停.
    if (_exporting) {
      _hidden = null;
      return;
    }
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      _hidden ??= DateTime.now();
    }
    if (state == AppLifecycleState.resumed) {
      final hidden = _hidden;
      _hidden = null;
      if (hidden != null) {
        ref.read(speedProvider).onBackground(DateTime.now().difference(hidden));
      }
    }
  }

  Future<void> _openPauseDialog() async {
    if (!mounted) return;
    final view = ref.read(speedProvider).view;
    if (view == null || !view.paused || view.done) {
      _pauseDialog = false;
      return;
    }
    final colors = AppColors.of(context);
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: colors.bg,
      builder: (context) => const BreakDialog(),
    );
    if (mounted) await ref.read(appProvider).voice.stop();
    _pauseDialog = false;
    if (!mounted) return;
    final current = ref.read(speedProvider).view;
    if (current != null && current.paused && !current.done) {
      ref.read(speedProvider).resumeRunning();
    }
  }

  @override
  Widget build(BuildContext context) {
    final speed = ref.watch(speedProvider);
    final view = speed.view;
    if (speed.reportDue && view != null && view.done) {
      speed.reportDue = false;
      final misses = view.misses;
      final correct = view.correct;
      final elapsed = view.elapsedMs;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!context.mounted) return;
        final again = await showTrainingReport(
          context,
          correct: correct,
          wrong: misses.length,
          elapsed: clockLabel(elapsed),
          onSaveWrongs: misses.isEmpty
              ? null
              : () => ref.read(appProvider).bookRoundMisses(misses),
          bookWrongs: ref.read(appProvider).settings.bookWrongs,
          onBookWrongs: (value) {
            final app = ref.read(appProvider);
            return app.updateSettings(app.settings.copyWith(bookWrongs: value));
          },
        );
        if (!context.mounted) return;
        if (again) {
          await ref.read(speedProvider).repeat();
          return;
        }
        context.go('/child');
      });
    }
    if (view == null) {
      return PageFrame(
        title: Copy.of(context).speedDrill,
        body: AppButton(
          label: Copy.of(context).backToToday,
          onPressed: () => context.go('/child'),
        ),
      );
    }
    if (view.paused && !view.done && !_pauseDialog) {
      _pauseDialog = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _openPauseDialog());
    }
    final finished = view.done;
    final item =
        view.current ??
        (finished && view.items.isNotEmpty ? view.items.last : null);
    final t = Copy.of(context);
    final daily =
        view.recordType == 'daily' ||
        (view.recordType.isEmpty && isDailyPractice(view.config, view.grade));
    final roundTitle = daily ? t.dailyPractice : t.speedDrill;
    final total = view.roundCount;
    final done = view.index.clamp(0, total);
    final next = !finished && view.index + 1 < view.items.length
        ? view.items[view.index + 1].prompt
        : null;
    Future<void> leave() async {
      final choice = await showLeaveRound(
        context,
        title: t.pick('离开这一轮？', 'Leave this round?'),
        body: t.pick(
          '已答的题会留到今天结束。',
          'Answered questions stay on this round until the day ends.',
        ),
        confirm: t.pick('离开', 'Leave'),
        cancel: t.pick('留下', 'Stay'),
        saveLabel: t.saveToMistakeBook,
      );
      if (!choice.leave || !context.mounted) return;
      if (choice.saveWrongs) {
        final misses = ref.read(speedProvider).view?.misses ?? const [];
        await ref.read(appProvider).bookRoundMisses(misses);
      }
      if (!context.mounted) return;
      await speed.leave();
      if (context.mounted) context.go('/child');
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) leave();
      },
      child: PageFrame(
        scroll: false,
        padding: EdgeInsets.zero,
        title: roundTitle,
        body: HardwareKeys(
          enabled:
              !finished && !view.paused && !view.locked && view.current != null,
          onKey: speed.key,
          onSubmit: speed.submit,
          child: DrillBoard(
            title: roundTitle,
            onBack: leave,
            tally: '$done/$total',
            clock: view.paused ? null : clockLabel(view.elapsedMs),
            action: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _pdfButton(view),
                IconButton(
                  tooltip: t.pick('暂停', 'Pause'),
                  onPressed: speed.pause,
                  icon: const Icon(Icons.pause),
                ),
              ],
            ),
            previousPrompt: finished || view.paused
                ? null
                : view.previousPrompt,
            previousAnswer: finished || view.paused
                ? null
                : view.previousAnswer,
            previousCorrect: finished || view.paused
                ? null
                : view.previousCorrect,
            prompt: view.paused ? '' : (item?.prompt ?? ''),
            value: finished || view.paused ? '' : view.draft,
            mark: finished || view.paused ? null : view.mark,
            nextPrompt: view.paused ? null : next,
            showAnswer: !finished && !view.paused,
            keysEnabled:
                !finished &&
                !view.paused &&
                !view.locked &&
                view.current != null,
            onKey: speed.key,
            onReplace: speed.replaceDraft,
            onSubmit: speed.submit,
          ),
        ),
      ),
    );
  }
}

class SpeedDonePage extends ConsumerStatefulWidget {
  const SpeedDonePage({super.key});

  @override
  ConsumerState<SpeedDonePage> createState() => _SpeedDonePageState();
}

class _SpeedDonePageState extends ConsumerState<SpeedDonePage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _report());
  }

  Future<void> _report() async {
    final view = ref.read(speedProvider).view;
    if (!mounted) return;
    if (view == null) {
      context.go('/child');
      return;
    }
    final again = await showTrainingReport(
      context,
      correct: view.correct,
      wrong: view.misses.length,
      elapsed: clockLabel(view.elapsedMs),
      onSaveWrongs: view.misses.isEmpty
          ? null
          : () => ref.read(appProvider).bookRoundMisses(view.misses),
      bookWrongs: ref.read(appProvider).settings.bookWrongs,
      onBookWrongs: (value) {
        final app = ref.read(appProvider);
        return app.updateSettings(app.settings.copyWith(bookWrongs: value));
      },
    );
    if (!mounted) return;
    if (again) {
      await ref.read(speedProvider).repeat();
      if (mounted) context.go('/speed/run');
      return;
    }
    context.go('/child');
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.of(context).bg,
      child: const SizedBox.expand(),
    );
  }
}

class BreakDialog extends ConsumerStatefulWidget {
  const BreakDialog({super.key});

  @override
  ConsumerState<BreakDialog> createState() => _BreakDialogState();
}

class _BreakDialogState extends ConsumerState<BreakDialog> {
  var _reading = false;
  var _titleTaps = 0;

  Future<void> _read(String text, String language) async {
    if (_reading) return;
    _reading = true;
    try {
      await ref.read(appProvider).voice.speakSentence(text, language: language);
    } finally {
      _reading = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Copy.of(context);
    final colors = AppColors.of(context);
    return PopScope(
      canPop: false,
      child: Dialog(
        backgroundColor: colors.surface,
        insetPadding: const EdgeInsets.all(AppSpace.s16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpace.rLg),
          side: BorderSide(color: colors.border),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.s24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  _titleTaps += 1;
                  if (_titleTaps == 8) {
                    ref.read(appProvider).grantSessionVip();
                  }
                },
                child: Text(
                  t.breakTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              const SizedBox(height: AppSpace.s12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  IconButton(
                    tooltip: t.breakBody,
                    onPressed: () => _read(t.breakBody, t.language),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints.tightFor(
                      width: 32,
                      height: 32,
                    ),
                    icon: const Icon(
                      Icons.volume_up_rounded,
                      size: 32,
                      color: Color(0xFF8A7F73),
                    ),
                  ),
                  const SizedBox(width: AppSpace.s8),
                  Expanded(
                    child: Text(
                      t.breakBody,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.s24),
              AppButton(
                label: t.breakReady,
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
