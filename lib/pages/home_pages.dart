import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../app/providers.dart';
import '../app/theme.dart';
import '../domain/core.dart';
import '../domain/engine.dart';
import '../l10n/copy.dart';
import '../l10n/trick_zh.dart';
import '../ui/avatars.dart';
import '../ui/delete_child_dialog.dart';
import '../ui/home_child_photo_grade_button.dart';
import '../ui/kit.dart';
import '../ui/pinned_child_header.dart';
import '../ui/platform_prompt.dart';
import 'avatar_crop_page.dart';
import 'speed_form.dart';

class LoadingPage extends ConsumerWidget {
  const LoadingPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final app = ref.watch(appProvider);
    final t = Copy.of(context);
    return PageFrame(
      title: 'StepMath',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            app.bootError ?? t.opening,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpace.s16),
          const SkeletonBlock(),
          const SizedBox(height: AppSpace.s16),
          const SkeletonBlock(height: 16),
          if (app.bootError != null) ...[
            const SizedBox(height: AppSpace.s24),
            AppButton(label: t.tryAgain, onPressed: () => app.boot()),
          ],
        ],
      ),
    );
  }
}

class StartPage extends ConsumerWidget {
  const StartPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Copy.of(context);
    return PageFrame(
      title: 'StepMath',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(t.whoUses, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpace.s8),
          Text(t.whoUsesBody, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: AppSpace.s24),
          AppButton(
            label: t.parentOrTeacher,
            onPressed: () => context.go('/learner/new'),
          ),
          const SizedBox(height: AppSpace.s12),
          AppButton(
            label: t.tryAsGuest,
            secondary: true,
            onPressed: () => context.go('/learner/new?guest=1'),
          ),
        ],
      ),
    );
  }
}

class LearnerFormPage extends ConsumerStatefulWidget {
  const LearnerFormPage({super.key, required this.guest, this.learnerId});

  final bool guest;
  final String? learnerId;

  @override
  ConsumerState<LearnerFormPage> createState() => _LearnerFormPageState();
}

class _LearnerFormPageState extends ConsumerState<LearnerFormPage> {
  late final TextEditingController _name;
  String? _grade;
  String? _avatar;
  String? _originalAvatar;
  String? _error;
  bool _busy = false;
  bool _committed = false;

  bool _seededName = false;

  @override
  void initState() {
    super.initState();
    final editing = widget.learnerId == null
        ? null
        : ref.read(appProvider).learnerById(widget.learnerId!);
    _name = TextEditingController(text: editing?.displayName ?? '');
    _grade = editing?.grade ?? (widget.guest ? '1' : null);
    _avatar =
        editing?.avatar ??
        learnerAvatarIds[Random().nextInt(learnerAvatarIds.length)];
    _originalAvatar = editing?.avatar;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      precacheLearnerAvatars(context);
    });
  }

  @override
  void dispose() {
    if (!_committed) _forgetPhoto(_avatar, keep: _originalAvatar);
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = ref.watch(appProvider);
    final t = Copy.of(context);
    final avatar = _avatar ?? learnerAvatarIds.first;
    if (widget.guest && !_seededName) {
      _seededName = true;
      _name.text = t.guest;
    }
    if (!app.settings.signedIn) {
      return PageFrame(
        title: t.addLearner,
        leading: IconButton(
          tooltip: t.back,
          onPressed: () => context.go('/prefs'),
          icon: const Icon(Icons.arrow_back),
        ),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(t.signInToAddLearner),
            const SizedBox(height: AppSpace.s16),
            AppButton(label: t.signIn, onPressed: () => context.go('/sign-in')),
          ],
        ),
      );
    }
    final editing = widget.learnerId != null;
    return PageFrame(
      title: editing ? t.editLearner : (widget.guest ? t.guest : t.addLearner),
      banner: app.banner,
      leading: IconButton(
        tooltip: t.back,
        onPressed: () => context.go('/prefs'),
        icon: const Icon(Icons.arrow_back),
      ),
      bottom: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.s16,
          0,
          AppSpace.s16,
          AppSpace.s16,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpace.s8),
                child: Text(
                  _error!,
                  style: TextStyle(color: AppColors.of(context).danger),
                ),
              ),
            AppButton(
              label: t.save,
              busy: _busy,
              onPressed: _grade == null || _busy
                  ? null
                  : () async {
                      setState(() {
                        _busy = true;
                        _error = null;
                      });
                      final error = widget.learnerId == null
                          ? await app.createLearner(
                              name: _name.text,
                              grade: _grade!,
                              avatar: avatar,
                              guest: widget.guest,
                            )
                          : await app.updateLearner(
                              id: widget.learnerId!,
                              name: _name.text,
                              grade: _grade!,
                              avatar: avatar,
                            );
                      if (!mounted) return;
                      if (error != null) {
                        setState(() {
                          _busy = false;
                          _error = error;
                        });
                        return;
                      }
                      _committed = true;
                      _forgetPhoto(_originalAvatar, keep: avatar);
                      if (!context.mounted) return;
                      if (widget.guest && widget.learnerId == null) {
                        await app.enterChild(app.activeLearnerId!);
                        if (!context.mounted) return;
                        context.go('/child');
                      } else {
                        context.go('/prefs');
                      }
                    },
            ),
            if (editing) ...[
              const SizedBox(height: AppSpace.s12),
              TextButton(
                onPressed: _busy ? null : _delete,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.of(context).danger,
                  disabledForegroundColor: AppColors.of(context).textMuted,
                  backgroundColor: Colors.transparent,
                  minimumSize: const Size.fromHeight(AppSpace.minTarget),
                  shape: const RoundedRectangleBorder(),
                ),
                child: Text(t.delete),
              ),
            ],
          ],
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: AppSpace.s8),
          Center(
            child: Semantics(
              button: true,
              label: t.chooseAvatar,
              child: InkWell(
                onTap: _busy ? null : _chooseAvatar,
                customBorder: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
                child: ChildAvatar(id: avatar, size: 96),
              ),
            ),
          ),
          const SizedBox(height: AppSpace.s16),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: _name,
            builder: (context, value, _) {
              final colors = AppColors.of(context);
              return TextField(
                controller: _name,
                maxLength: 60,
                textAlign: TextAlign.center,
                decoration: InputDecoration(
                  hintText: t.enterName,
                  counterText: '',
                  suffixText: '${value.text.characters.length}/60',
                  suffixStyle: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: colors.textMuted),
                ),
              );
            },
          ),
          const SizedBox(height: AppSpace.s16),
          Text(t.gradeWord, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpace.s8),
          for (var row = 0; row < grades.length; row += 3) ...[
            if (row > 0) const SizedBox(height: AppSpace.s8),
            Row(
              children: [
                for (var column = 0; column < 3; column++) ...[
                  if (column > 0) const SizedBox(width: AppSpace.s8),
                  Expanded(
                    child: _GradeChoice(
                      label: t.grade(grades[row + column]),
                      selected: _grade == grades[row + column],
                      onTap: () =>
                          setState(() => _grade = grades[row + column]),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _chooseAvatar() async {
    final choice = await showChildAvatarChoices(
      context,
      selected: _avatar ?? learnerAvatarIds.first,
    );
    if (!mounted || choice == null) return;
    if (choice == childAvatarCamera || choice == childAvatarGallery) {
      await _pickPhoto(
        choice == childAvatarCamera ? ImageSource.camera : ImageSource.gallery,
      );
      return;
    }
    await _dropPendingPhoto();
    if (mounted) setState(() => _avatar = choice);
  }

  Future<void> _pickPhoto(ImageSource source) async {
    setState(() => _busy = true);
    try {
      final picked = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1600,
        imageQuality: 90,
      );
      if (picked == null || !mounted) return;
      final raw = await picked.readAsBytes();
      if (!mounted) return;
      final cropped = await Navigator.of(context).push<Uint8List>(
        MaterialPageRoute(
          builder: (_) => AvatarCropPage(bytes: raw, square: true),
        ),
      );
      if (cropped == null || !mounted) return;
      final keep = await confirmAvatarPreview(
        context,
        MemoryImage(cropped),
        square: true,
      );
      if (!keep || !mounted) return;
      final dir = await getApplicationDocumentsDirectory();
      final folder = Directory('${dir.path}/learner-avatars');
      if (!folder.existsSync()) await folder.create(recursive: true);
      final path =
          '${folder.path}/learner-avatar-${DateTime.now().microsecondsSinceEpoch}.png';
      final file = File(path);
      await file.writeAsBytes(cropped, flush: true);
      await FileImage(file).evict();
      await _dropPendingPhoto();
      if (!mounted) return;
      setState(() => _avatar = photoAvatarId(path));
    } catch (_) {
      if (!mounted) return;
      showPlatformMessage(context, Copy.of(context).photoNotSaved);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _dropPendingPhoto() async {
    _forgetPhoto(_avatar, keep: _originalAvatar);
  }

  void _forgetPhoto(String? id, {required String? keep}) {
    if (id == null || id == keep || !isPhotoAvatar(id)) return;
    final path = photoAvatarPath(id);
    if (path == null) return;
    final file = File(path);
    if (file.existsSync()) file.deleteSync();
  }

  /// Child cards on the Me page open this form. Delete uses the shared dialog.
  Future<void> _delete() async {
    final id = widget.learnerId;
    if (id == null || _busy) return;
    final app = ref.read(appProvider);
    final t = Copy.of(context);
    final saved = app.learnerById(id)?.displayName ?? '';
    final childName = _name.text.trim().isEmpty ? saved : _name.text.trim();
    var removed = false;
    await showDeleteChildConfirmDialog(
      context: context,
      childName: childName.isEmpty ? t.learnerStem : childName,
      onConfirm: (pin) async {
        if (!mounted) return t.parentCodeWrong;
        setState(() {
          _busy = true;
          _error = null;
        });
        removed = await app.removeLearner(
          id,
          pin,
          again: app.settings.parentPinHash == null ? pin : null,
        );
        if (removed) return null;
        if (mounted) setState(() => _busy = false);
        final until = app.settings.pinLockedUntil;
        final now = DateTime.now();
        if (until != null && now.isBefore(until)) {
          return t.parentCodeWait(until.difference(now).inSeconds + 1);
        }
        return t.parentCodeWrong;
      },
    );
    if (!mounted || !removed) return;
    context.go('/prefs');
  }
}

class _GradeChoice extends StatelessWidget {
  const _GradeChoice({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final radius = BorderRadius.circular(AppSpace.rSm);
    return Material(
      color: selected ? colors.accent : colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: selected ? colors.accent : colors.border),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        splashFactory: InkRipple.splashFactory,
        child: SizedBox(
          height: AppSpace.minTarget,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s8),
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontSize: 12,
                    color: selected ? colors.onAccent : colors.text,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class AdultHomePage extends ConsumerWidget {
  const AdultHomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final app = ref.watch(appProvider);
    final t = Copy.of(context);
    return PageFrame(
      title: t.learners,
      banner: app.banner,
      actions: [
        IconButton(
          tooltip: t.settings,
          onPressed: () => context.go('/settings'),
          icon: const Icon(Icons.settings),
        ),
      ],
      body: app.learners.isEmpty
          ? _empty(context)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final learner in app.learners)
                  _LearnerRow(learner: learner),
                AppButton(
                  label: t.addLearner,
                  onPressed: () => context.go('/learner/new'),
                ),
                const SizedBox(height: AppSpace.s12),
                AppButton(
                  label: t.tryAsGuest,
                  secondary: true,
                  onPressed: () => context.go('/learner/new?guest=1'),
                ),
              ],
            ),
    );
  }

  Widget _empty(BuildContext context) {
    final t = Copy.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          t.addLearnerToStart,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: AppSpace.s16),
        AppButton(
          label: t.addLearner,
          onPressed: () => context.go('/learner/new'),
        ),
      ],
    );
  }
}

class LearnerHub extends ConsumerWidget {
  const LearnerHub({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final app = ref.watch(appProvider);
    final t = Copy.of(context);
    final empty = app.learners.isEmpty;
    final signedIn = app.settings.signedIn;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                t.learners,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            if (signedIn)
              TextButton(
                onPressed: () => openLearnerForm(context, guest: false),
                child: Text(t.addLearner),
              ),
          ],
        ),
        const SizedBox(height: AppSpace.s8),
        if (empty)
          Text(
            signedIn ? t.addLearnerFirst : t.signInToAddLearner,
            style: Theme.of(context).textTheme.bodyMedium,
          )
        else
          for (final learner in app.learners) _LearnerRow(learner: learner),
        if (!signedIn && !empty) ...[
          const SizedBox(height: AppSpace.s8),
          Text(
            t.signInToAddLearner,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ],
    );
  }
}

void openLearnerForm(BuildContext context, {required bool guest}) {
  context.go(guest ? '/learner/new?guest=1' : '/learner/new');
}

Future<void> _openLearner(
  BuildContext context,
  WidgetRef ref,
  String loc,
) async {
  final app = ref.read(appProvider);
  final learnerId = loc.split('/').last.split('?').first;
  final id = loc.contains('learner=')
      ? Uri.parse(loc).queryParameters['learner']
      : learnerId;
  if (app.childMode && id != null && app.activeLearnerId != id) {
    await app.enterChild(id);
  }
  if (context.mounted) context.go(loc);
}

class _LearnerRow extends ConsumerWidget {
  const _LearnerRow({required this.learner});

  final Learner learner;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final app = ref.watch(appProvider);
    final t = Copy.of(context);
    final guest = learner.isGuest ? '${t.guest} · ' : '';
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TrickCard(
            leading: ChildAvatar(id: learner.avatar, size: 48),
            title: learner.displayName,
            caption:
                '$guest${t.grade(learner.grade)} · ${t.dayStreak(learner.streakCount)}',
            captionStyle: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(fontSize: 12),
            onPressed: () async {
              await app.enterChild(learner.id);
              if (context.mounted) context.go('/child');
            },
          ),
          Wrap(
            spacing: AppSpace.s8,
            runSpacing: AppSpace.s8,
            children: [
              OutlinedButton(
                onPressed: () =>
                    _openLearner(context, ref, '/report/${learner.id}'),
                child: Text(t.report),
              ),
              OutlinedButton(
                onPressed: () =>
                    _openLearner(context, ref, '/tricks?learner=${learner.id}'),
                child: Text(t.trickLibrary),
              ),
              HomeChildPhotoGradeButton(learnerId: learner.id),
            ],
          ),
          const SizedBox(height: AppSpace.s16),
        ],
      ),
    );
  }
}

class ChildHomePage extends ConsumerWidget {
  const ChildHomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final app = ref.watch(appProvider);
    final learner = app.active;
    final t = Copy.of(context);
    if (learner == null) {
      return PageFrame(title: t.todayPractice, body: const SizedBox.shrink());
    }
    final drills = factDrills(learner.grade);
    final mine = app.catalog
        .forGrade(learner.grade)
        .where((trick) => trick.ready)
        .take(3);
    final colors = AppColors.of(context);
    return PageFrame(
      title: t.todayPractice,
      banner: app.banner,
      scroll: false,
      body: PinnedChildHeader(
        header: (collapsed) => _LearnerHomeCard(
          collapsed: collapsed,
          learnerId: learner.id,
          avatarId: learner.avatar,
          name: learner.displayName,
          gradeLabel: t.grade(learner.grade),
          streakLabel: t.pick(
            '${learner.streakCount}天',
            '${learner.streakCount} days',
          ),
          streakNotice: learner.streakNotice == 'held'
              ? t.skipKept
              : learner.streakNotice == 'reset'
              ? t.streakReset
              : null,
          onTraining: () => context.go('/training/${app.clock.today}'),
          onWrongBook: () => context.go('/review'),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _DailyPracticeCard(
              tally: app.todayDaily,
              stars: app.todayDailyStars,
              onPressed: () => _startDaily(context, ref, learner.grade),
            ),
            const SizedBox(height: AppSpace.s16),
            SpeedHomeCard(
              key: ValueKey(learner.id),
              level: learner.grade,
              initial: app.speedConfigFor(learner),
              onChanged: (config) =>
                  ref.read(appProvider).rememberSpeedConfig(learner.id, config),
              onStart: (config) => _openSpeed(context, ref, config),
            ),
            const SizedBox(height: AppSpace.s16),
            _TrainingCard(
              fill: colors.butter,
              children: [
                _SectionLabel(
                  title: t.mathTricks,
                  color: colors.butter,
                  icon: Icons.auto_awesome_outlined,
                  onPressed: () => context.go('/tricks'),
                ),
                for (final trick in mine)
                  _PracticeRow(
                    icon: Icons.lightbulb_outline,
                    title: localizeTrick(trick, t).title,
                    caption: trick.example.prompt,
                    onPressed: () => context.go('/tricks/${trick.id}'),
                  ),
              ],
            ),
            const SizedBox(height: AppSpace.s16),
            _TrainingCard(
              fill: const Color(0xFFE7F3EA),
              children: [
                _SectionLabel(
                  title: t.facts,
                  color: const Color(0xFFE7F3EA),
                  icon: Icons.calculate_outlined,
                  onPressed: () => context.go('/tricks?tab=facts'),
                ),
                for (final drill in drills)
                  _PracticeRow(
                    icon: Icons.calculate_outlined,
                    title: t.factTitle(drill.title),
                    caption: drill.sample,
                    onPressed: () => _startDrill(context, ref, drill),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openSpeed(
    BuildContext context,
    WidgetRef ref,
    SpeedConfig config,
  ) async {
    await ref.read(speedProvider).start(config);
    if (context.mounted) context.go('/speed/run');
  }

  Future<void> _startDaily(
    BuildContext context,
    WidgetRef ref,
    String grade,
  ) async {
    final app = ref.read(appProvider);
    final snapshot = app.snapshot;
    final open = openDailyPractice(snapshot, grade, app.clock.today);
    if (snapshot != null && open != null) {
      await ref.read(speedProvider).resume(snapshot);
    } else {
      await ref
          .read(speedProvider)
          .start(dailyPractice(grade), recordType: 'daily');
    }
    if (context.mounted) context.go('/speed/run');
  }

  Future<void> _startDrill(
    BuildContext context,
    WidgetRef ref,
    FactDrill drill,
  ) async {
    await ref
        .read(speedProvider)
        .start(drill.config, recordType: 'fact:${drill.title}');
    if (context.mounted) context.go('/speed/run');
  }
}

class _LearnerHomeCard extends StatelessWidget {
  const _LearnerHomeCard({
    required this.learnerId,
    required this.avatarId,
    required this.name,
    required this.gradeLabel,
    required this.streakLabel,
    required this.onTraining,
    required this.onWrongBook,
    this.streakNotice,
    this.collapsed = false,
  });

  final String learnerId;
  final String avatarId;
  final String name;
  final String gradeLabel;
  final String streakLabel;
  final String? streakNotice;
  final VoidCallback onTraining;
  final VoidCallback onWrongBook;
  final bool collapsed;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final theme = Theme.of(context);
    final reduce = MediaQuery.disableAnimationsOf(context);
    final radius = BorderRadius.circular(AppSpace.rLg);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: radius,
        border: Border.all(color: colors.border),
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: AnimatedSize(
          duration: reduce ? Duration.zero : const Duration(milliseconds: 280),
          curve: Curves.easeInOut,
          alignment: Alignment.topCenter,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(
                  AppSpace.s16,
                  collapsed ? 10 : AppSpace.s16,
                  AppSpace.s16,
                  collapsed ? 10 : AppSpace.s12,
                ),
                child: _HomeIdentity(
                  avatarId: avatarId,
                  name: name,
                  gradeLabel: gradeLabel,
                  streakLabel: streakLabel,
                  avatarSize: collapsed ? 40 : childPortraitSize,
                  collapsed: collapsed,
                ),
              ),
              if (!collapsed && streakNotice != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpace.s16,
                    0,
                    AppSpace.s16,
                    AppSpace.s12,
                  ),
                  child: Text(
                    streakNotice!,
                    textAlign: TextAlign.start,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: _homeFlame,
                    ),
                  ),
                ),
              if (!collapsed) ...[
                Divider(height: 1, thickness: 1, color: colors.border),
                SizedBox(
                  height: AppSpace.header,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: _LearnerHomeAction(
                          icon: Icons.history_outlined,
                          label: 'Records',
                          onPressed: onTraining,
                        ),
                      ),
                      _HomeActionDivider(color: colors.border),
                      Expanded(
                        child: _LearnerHomeAction(
                          icon: Icons.menu_book_outlined,
                          label: 'Mistakes',
                          onPressed: onWrongBook,
                        ),
                      ),
                      _HomeActionDivider(color: colors.border),
                      Expanded(
                        child: HomeChildPhotoGradeButton(
                          learnerId: learnerId,
                          compact: true,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Burnt sienna. Passes WCAG AA for this text on the cream page.
const _homeFlame = Color(0xFF8A4B1F);

/// Grade and streak share this size, smaller than the learner name.
const _homeMetaSize = 12.0;

class _HomeIdentity extends StatelessWidget {
  const _HomeIdentity({
    required this.avatarId,
    required this.name,
    required this.gradeLabel,
    required this.streakLabel,
    required this.avatarSize,
    required this.collapsed,
  });

  final String avatarId;
  final String name;
  final String gradeLabel;
  final String streakLabel;
  final double avatarSize;
  final bool collapsed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final nameStyle = theme.textTheme.titleMedium;
    final grade = gradeLabel.isEmpty
        ? null
        : ChildGradeChip(label: gradeLabel, fontSize: _homeMetaSize);
    final nameText = Text(
      name,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: nameStyle,
    );
    final streak = Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: _HomeStreak(label: streakLabel),
    );
    final gradeRow = Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [if (grade != null) grade, const Spacer(), streak],
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        ChildAvatar(id: avatarId, size: avatarSize),
        const SizedBox(width: AppSpace.s12),
        Expanded(
          child: collapsed
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Flexible(child: nameText),
                    if (grade != null) ...[
                      const SizedBox(width: AppSpace.s8),
                      grade,
                    ],
                    const Spacer(),
                    streak,
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Align(alignment: Alignment.centerLeft, child: nameText),
                    const SizedBox(height: AppSpace.s4),
                    gradeRow,
                  ],
                ),
        ),
      ],
    );
  }
}

class _HomeStreak extends StatelessWidget {
  const _HomeStreak({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        const Icon(
          Icons.local_fire_department_outlined,
          size: _homeMetaSize + 2,
          color: _homeFlame,
        ),
        const SizedBox(width: AppSpace.s4),
        Text(
          label,
          maxLines: 1,
          softWrap: false,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            fontSize: _homeMetaSize,
            height: 1.2,
            color: _homeFlame,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _HomeActionDivider extends StatelessWidget {
  const _HomeActionDivider({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 1,
      child: Center(
        child: SizedBox(width: 1, height: 28, child: ColoredBox(color: color)),
      ),
    );
  }
}

class _LearnerHomeAction extends StatelessWidget {
  const _LearnerHomeAction({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return InkWell(
      onTap: onPressed,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 20, color: colors.text),
            const SizedBox(width: 6),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 14,
                    color: colors.text,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DailyPracticeCard extends StatelessWidget {
  const _DailyPracticeCard({
    required this.tally,
    required this.stars,
    required this.onPressed,
  });

  final DailyPracticeTally tally;
  final int stars;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final t = Copy.of(context);
    final colors = AppColors.of(context);
    final radius = BorderRadius.circular(AppSpace.rLg);
    return Material(
      color: colors.peach,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: radius),
      child: InkWell(
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.s16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.calendar_today_outlined,
                    size: 20,
                    color: colors.text,
                  ),
                  const SizedBox(width: AppSpace.s8),
                  Expanded(
                    child: Text(
                      t.dailyPractice,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  _DailyStars(stars: stars),
                ],
              ),
              const SizedBox(height: AppSpace.s12),
              Row(
                children: [
                  Expanded(
                    child: _DailyFigure(
                      icon: Icons.tag_outlined,
                      value: '${tally.answered}',
                    ),
                  ),
                  const _DailyDash(),
                  Expanded(
                    child: _DailyFigure(
                      icon: Icons.check_outlined,
                      value: tally.accuracyLabel,
                    ),
                  ),
                  const _DailyDash(),
                  Expanded(
                    child: _DailyFigure(
                      icon: Icons.schedule_outlined,
                      value: clockLabel(tally.durationMs),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DailyStars extends StatelessWidget {
  const _DailyStars({required this.stars});

  final int stars;

  @override
  Widget build(BuildContext context) {
    final earned = stars.clamp(0, 3);
    return Semantics(
      container: true,
      label: '$earned',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 3; i++)
            Icon(
              i < earned ? Icons.star_rounded : Icons.star_outline_rounded,
              size: 28,
              color: _homeFlame,
            ),
        ],
      ),
    );
  }
}

class _DailyDash extends StatelessWidget {
  const _DailyDash();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 8,
      height: 40,
      child: CustomPaint(
        painter: _DailyDashPainter(AppColors.of(context).textMuted),
      ),
    );
  }
}

class _DailyDashPainter extends CustomPainter {
  const _DailyDashPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1
      ..strokeCap = StrokeCap.round;
    const dash = 3.0;
    const gap = 3.0;
    final x = size.width / 2;
    var y = 0.0;
    while (y < size.height) {
      final end = y + dash > size.height ? size.height : y + dash;
      canvas.drawLine(Offset(x, y), Offset(x, end), paint);
      y += dash + gap;
    }
  }

  @override
  bool shouldRepaint(covariant _DailyDashPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}

class _DailyFigure extends StatelessWidget {
  const _DailyFigure({required this.icon, required this.value});

  final IconData icon;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = AppColors.of(context);
    return Column(
      children: [
        Icon(icon, size: 18, color: colors.textMuted),
        const SizedBox(height: AppSpace.s4),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: theme.textTheme.headlineSmall?.copyWith(
              color: colors.text,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _TrainingCard extends StatelessWidget {
  const _TrainingCard({required this.children, this.fill});

  final List<Widget> children;
  final Color? fill;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final lines = <Widget>[];
    Widget? previous;
    for (final child in children) {
      if (previous != null &&
          (child is _SectionLabel || previous is! _SectionLabel)) {
        lines.add(Divider(height: 1, thickness: 1, color: colors.border));
      }
      lines.add(child);
      previous = child;
    }
    final radius = BorderRadius.circular(AppSpace.rLg);
    return Material(
      color: fill ?? colors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: radius),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: lines,
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({
    required this.title,
    required this.onPressed,
    this.color,
    this.icon,
  });

  final String title;
  final VoidCallback onPressed;
  final Color? color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Material(
      color: color ?? colors.sunken,
      child: InkWell(
        onTap: onPressed,
        child: Container(
          height: AppSpace.header,
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: colors.border)),
          ),
          child: Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 20, color: colors.text),
                const SizedBox(width: AppSpace.s8),
              ],
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: colors.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}

class _PracticeRow extends StatelessWidget {
  const _PracticeRow({
    required this.title,
    required this.onPressed,
    this.caption = '',
    this.trailing,
    this.icon,
  });

  final String title;
  final String caption;
  final VoidCallback? onPressed;
  final Widget? trailing;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final enabled = onPressed != null;
    return InkWell(
      onTap: onPressed,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 72),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.s16,
            vertical: AppSpace.s12,
          ),
          child: Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 22, color: colors.text),
                const SizedBox(width: AppSpace.s12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: enabled ? colors.text : colors.textMuted,
                      ),
                    ),
                    if (caption.isNotEmpty) ...[
                      const SizedBox(height: AppSpace.s4),
                      Text(
                        caption,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing != null) trailing!,
              if (enabled)
                Icon(Icons.chevron_right_rounded, color: colors.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}

class SpeedHomeCard extends StatefulWidget {
  const SpeedHomeCard({
    super.key,
    required this.level,
    required this.initial,
    required this.onStart,
    this.onChanged,
  });

  final String level;
  final SpeedConfig initial;
  final Future<void> Function(SpeedConfig config) onStart;
  final Future<void> Function(SpeedConfig config)? onChanged;

  @override
  State<SpeedHomeCard> createState() => _SpeedHomeCardState();
}

class _SpeedHomeCardState extends State<SpeedHomeCard> {
  late SpeedConfig _config;

  @override
  void initState() {
    super.initState();
    _config = widget.initial;
  }

  @override
  void didUpdateWidget(covariant SpeedHomeCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.level != widget.level ||
        !_sameSpeed(_config, widget.initial)) {
      _config = widget.initial;
    }
  }

  bool _sameSpeed(SpeedConfig a, SpeedConfig b) {
    return a.operation == b.operation &&
        a.digitMin == b.digitMin &&
        a.digitMax == b.digitMax &&
        a.limitMode == b.limitMode &&
        a.limitValue == b.limitValue;
  }

  @override
  Widget build(BuildContext context) {
    final t = Copy.of(context);
    final colors = AppColors.of(context);
    final theme = Theme.of(context);
    final summary = _config.summary(language: t.language);
    final examples = speedExamplePrompts(_config, widget.level);
    final shown = _config.operation == 'mixed'
        ? examples.take(3).toList()
        : examples.take(1).toList();
    final radius = BorderRadius.circular(AppSpace.rLg);
    return Material(
      color: colors.sky,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: radius),
      child: InkWell(
        onTap: () => widget.onStart(_config),
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.s16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(Icons.timer_outlined, size: 20, color: colors.text),
                  const SizedBox(width: AppSpace.s8),
                  Expanded(
                    child: Text(
                      t.speedDrill,
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      foregroundColor: colors.text,
                      minimumSize: const Size(
                        AppSpace.minTarget,
                        AppSpace.minTarget,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpace.s8,
                      ),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: () async {
                      final next = await showSpeedSetupDialog(
                        context,
                        config: _config,
                        level: widget.level,
                      );
                      if (next != null && mounted) {
                        setState(() => _config = next);
                        await widget.onChanged?.call(next);
                      }
                    },
                    icon: const Icon(Icons.settings_outlined, size: 20),
                    label: Text(t.settings),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.s8),
              Text(summary, style: theme.textTheme.bodyMedium),
              if (shown.isNotEmpty) ...[
                const SizedBox(height: AppSpace.s8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          for (var i = 0; i < shown.length; i++) ...[
                            if (i > 0) const SizedBox(width: AppSpace.s12),
                            Flexible(
                              child: Text(
                                shown[i],
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                softWrap: false,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: colors.textMuted,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpace.s12),
                    Text(
                      'Start',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.text,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: AppSpace.s4),
                    Icon(
                      Icons.arrow_forward_rounded,
                      size: 18,
                      color: colors.text,
                    ),
                    const SizedBox(width: AppSpace.s12),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
