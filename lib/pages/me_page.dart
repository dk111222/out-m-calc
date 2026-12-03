import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../app/platform_auth.dart';
import '../app/providers.dart';
import '../app/session.dart';
import '../app/theme.dart';
import '../domain/core.dart';
import '../l10n/copy.dart';
import '../ui/avatars.dart';
import '../ui/gates.dart';
import '../ui/kit.dart';
import '../ui/platform_prompt.dart';
import 'avatar_crop_page.dart';

/// The parent tab.
///
/// Login type and the child list live on [AppController]. Widgets below
/// watch `appProvider` (Riverpod), so a sign-in or a new child rebuilds
/// the header, the cap, and the cards together.
class MePage extends ConsumerWidget {
  const MePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChildManageSection(),
        SizedBox(height: AppSpace.s16),
        SettingList(),
      ],
    );
  }
}

class AvatarHeader extends ConsumerStatefulWidget {
  const AvatarHeader({super.key});

  @override
  ConsumerState<AvatarHeader> createState() => _AvatarHeaderState();
}

class _AvatarHeaderState extends ConsumerState<AvatarHeader> {
  var _busy = false;

  @override
  Widget build(BuildContext context) {
    final app = ref.watch(appProvider);
    final t = Copy.of(context);
    final settings = app.settings;
    final guest = settings.accountProvider == 'guest';
    final name = _accountName(settings, t);
    return Column(
      children: [
        _AvatarButton(
          path: guest ? null : settings.accountAvatarPath,
          busy: _busy,
          onPressed: guest || _busy ? null : () => _edit(settings),
        ),
        const SizedBox(height: AppSpace.s12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: Text(
                name,
                style: Theme.of(context).textTheme.titleMedium,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
            ),
            if (settings.subscriptionActive) ...[
              const SizedBox(width: 6),
              const _VipMark(),
            ],
          ],
        ),
      ],
    );
  }

  Future<void> _edit(DeviceSettings settings) async {
    final source = await askAvatarSource(context);
    if (source == null || !mounted) return;
    setState(() => _busy = true);
    try {
      final picked = await ImagePicker().pickImage(
        source: source == ImageSourceChoice.camera
            ? ImageSource.camera
            : ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 90,
      );
      if (picked == null || !mounted) return;
      final raw = await picked.readAsBytes();
      if (!mounted) return;
      final cropped = await Navigator.of(context).push<Uint8List>(
        MaterialPageRoute(builder: (_) => AvatarCropPage(bytes: raw)),
      );
      if (cropped == null || !mounted) return;
      final keep = await confirmAvatarPreview(context, MemoryImage(cropped));
      if (!keep || !mounted) return;
      final dir = await getApplicationDocumentsDirectory();
      final path = '${dir.path}/account-avatar.png';
      final file = File(path);
      await file.writeAsBytes(cropped, flush: true);
      await FileImage(file).evict();
      final app = ref.read(appProvider);
      await app.updateSettings(
        app.settings.copyWith(
          accountAvatarPath: path,
          updatedAt: DateTime.now().toUtc(),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      showPlatformMessage(
        context,
        Copy.of(
          context,
        ).pick('这张照片没能保存。再试一次。', 'The photo could not be saved. Try again.'),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}

class _AvatarButton extends StatelessWidget {
  const _AvatarButton({
    required this.path,
    required this.busy,
    required this.onPressed,
  });

  final String? path;
  final bool busy;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final file = path == null ? null : File(path!);
    final hasFile = file != null && file.existsSync();
    final editable = onPressed != null;
    return Semantics(
      button: editable,
      label: editable ? Copy.of(context).editAvatar : null,
      child: Material(
        color: colors.sunken,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: 96,
            height: 96,
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (hasFile)
                  ClipOval(
                    child: Image.file(
                      file,
                      width: 96,
                      height: 96,
                      fit: BoxFit.cover,
                      key: ValueKey(
                        file.lastModifiedSync().millisecondsSinceEpoch,
                      ),
                    ),
                  )
                else
                  Icon(Icons.person, size: 40, color: colors.textMuted),
                if (busy) const CircularProgressIndicator(strokeWidth: 2),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ChildManageSection extends ConsumerWidget {
  const ChildManageSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final app = ref.watch(appProvider);
    final t = Copy.of(context);
    final cap = learnerCapFor(app.settings);
    final full = app.learners.length >= cap;
    final selectedId =
        app.activeLearnerId ??
        (app.learners.isEmpty ? null : app.learners.first.id);
    final cards = <Widget>[
      for (final learner in app.learners)
        _ProfileCard(
          label: learner.displayName,
          subtitle: t.grade(learner.grade),
          selected: learner.id == selectedId,
          avatar: ChildAvatar(id: learner.avatar, size: 48),
          onPressed: () => app.enterChild(learner.id),
          // Opens the editor. Its delete button uses showDeleteChildConfirmDialog.
          onLongPress: () => context.go('/learner/edit/${learner.id}'),
        ),
      _ProfileCard(
        label: t.addLearner,
        muted: full,
        avatar: const _AskAvatar(size: 48),
        onPressed: () {
          if (full) {
            showPlatformMessage(
              context,
              t.learnerLimitMessage(app.settings.accountProvider),
            );
            return;
          }
          context.go('/learner/new');
        },
      ),
    ];
    return SizedBox(
      height: 148,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: constraints.maxWidth),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < cards.length; i++) ...[
                    if (i > 0) const SizedBox(width: AppSpace.s12),
                    cards[i],
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.label,
    required this.avatar,
    required this.onPressed,
    this.subtitle,
    this.onLongPress,
    this.selected = false,
    this.muted = false,
  });

  final String label;
  final String? subtitle;
  final Widget avatar;
  final VoidCallback onPressed;
  final VoidCallback? onLongPress;
  final bool selected;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final radius = BorderRadius.circular(AppSpace.rLg);
    return Opacity(
      opacity: muted ? 0.45 : 1,
      child: SizedBox(
        width: 132,
        child: Material(
          color: selected
              ? colors.accent.withValues(alpha: 0.08)
              : colors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: BorderSide(
              color: selected ? colors.accent : colors.border,
              width: selected ? 2 : 1,
            ),
          ),
          child: InkWell(
            borderRadius: radius,
            onTap: onPressed,
            onLongPress: onLongPress,
            child: Padding(
              padding: const EdgeInsets.all(AppSpace.s12),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  avatar,
                  const SizedBox(height: AppSpace.s8),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: AppSpace.s4),
                    ChildGradeChip(label: subtitle!),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Same rounded square as a child portrait, with a question mark.
class _AskAvatar extends StatelessWidget {
  const _AskAvatar({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final radius = size * 0.22;
    return SizedBox(
      width: size,
      height: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: colors.border),
          boxShadow: colors.cardShadow,
        ),
        child: Center(
          child: Text(
            '?',
            style: TextStyle(
              fontSize: size * 0.46,
              height: 1,
              fontWeight: FontWeight.w600,
              color: colors.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}

class SettingList extends ConsumerWidget {
  const SettingList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final app = ref.watch(appProvider);
    final settings = app.settings;
    final t = Copy.of(context);
    final colors = AppColors.of(context);
    final signedIn = settings.signedIn;
    final rows = <Widget>[
      _SettingRow(
        icon: Icons.person_outline,
        label: signedIn ? null : t.notSignedInTitle,
        title: signedIn
            ? _AccountTitle(
                name: _accountName(settings, t),
                vip: settings.subscriptionActive,
              )
            : null,
        onTap: () => context.go(signedIn ? '/account' : '/sign-in'),
      ),
      _SettingRow(
        icon: Icons.delete_outline,
        label: t.clearData,
        onTap: () => clearStoredLearning(context, ref),
      ),
      _SettingSwitch(
        icon: Icons.volume_up_outlined,
        label: t.soundEffects,
        value: settings.soundEnabled,
        onChanged: (value) =>
            app.updateSettings(settings.copyWith(soundEnabled: value)),
      ),
      _SettingSwitch(
        icon: Icons.record_voice_over_outlined,
        label: t.readProblem,
        value: settings.readAloudEnabled,
        onChanged: (value) =>
            app.updateSettings(settings.copyWith(readAloudEnabled: value)),
      ),
      _SettingRow(
        icon: Icons.description_outlined,
        label: t.userAgreement,
        onTap: () => context.go('/terms?from=me'),
      ),
      _SettingRow(
        icon: Icons.shield_outlined,
        label: t.privacyPolicy,
        onTap: () => context.go('/settings/privacy?from=me'),
      ),
      _SettingRow(
        icon: Icons.info_outline,
        label: t.aboutUs,
        onTap: () => context.go('/about'),
      ),
    ];
    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpace.rLg),
        side: BorderSide(color: colors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) Divider(height: 1, color: colors.border),
            rows[i],
          ],
        ],
      ),
    );
  }
}

class _VipMark extends StatelessWidget {
  const _VipMark();

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.butter,
        borderRadius: BorderRadius.circular(AppSpace.rPill),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
        child: Text(
          Copy.of(context).vipLabel,
          style: TextStyle(
            fontSize: 10,
            height: 1.1,
            fontWeight: FontWeight.w700,
            color: colors.text,
          ),
        ),
      ),
    );
  }
}

class _AccountTitle extends StatelessWidget {
  const _AccountTitle({required this.name, required this.vip});

  final String name;
  final bool vip;

  @override
  Widget build(BuildContext context) {
    final t = Copy.of(context);
    final colors = AppColors.of(context);
    final row = DefaultTextStyle.of(context).style;
    final accountStyle = row.copyWith(
      color: colors.text,
      fontWeight: FontWeight.w600,
    );
    final nameStyle = accountStyle.copyWith(
      fontSize: (accountStyle.fontSize ?? 16) * 0.8,
      fontWeight: FontWeight.w500,
    );
    return Row(
      children: [
        Flexible(
          child: Text.rich(
            TextSpan(
              style: accountStyle,
              children: [
                TextSpan(text: t.accountWord),
                TextSpan(text: t.accountNameWrap(name), style: nameStyle),
              ],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (vip) ...[const SizedBox(width: 6), const _VipMark()],
      ],
    );
  }
}

class _SettingSwitch extends StatelessWidget {
  const _SettingSwitch({
    required this.icon,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final ink = colors.text;
    return SwitchListTile(
      secondary: Icon(icon, color: ink),
      title: Text(
        label,
        style: TextStyle(color: ink, fontWeight: FontWeight.w600),
      ),
      value: value,
      onChanged: onChanged,
      minTileHeight: AppSpace.minTarget,
    );
  }
}

class _SettingRow extends StatelessWidget {
  const _SettingRow({
    required this.icon,
    required this.onTap,
    this.label,
    this.title,
  });

  final IconData icon;
  final String? label;
  final Widget? title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final ink = colors.text;
    return ListTile(
      leading: Icon(icon, color: ink),
      title:
          title ??
          Text(
            label ?? '',
            style: TextStyle(color: ink, fontWeight: FontWeight.w600),
          ),
      trailing: Icon(Icons.chevron_right, color: colors.textMuted),
      onTap: onTap,
      minTileHeight: AppSpace.minTarget,
    );
  }
}

Future<void> _signOut(BuildContext context, WidgetRef ref) async {
  final leave = await confirmSignOut(context);
  if (!leave || !context.mounted) return;
  await _leaveForSignIn(context, ref);
}

Future<void> _switchAccount(BuildContext context, WidgetRef ref) async {
  await _leaveForSignIn(context, ref);
}

Future<void> _leaveForSignIn(BuildContext context, WidgetRef ref) async {
  final app = ref.read(appProvider);
  await endProviderSession(app.settings.accountProvider);
  await app.signOut();
  if (context.mounted) context.go('/sign-in');
}

class AccountSettingsPage extends ConsumerWidget {
  const AccountSettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final app = ref.watch(appProvider);
    final t = Copy.of(context);
    final settings = app.settings;
    final guest = settings.accountProvider == 'guest';
    return PageFrame(
      title: t.accountDetail,
      showTitle: true,
      leading: IconButton(
        tooltip: t.back,
        onPressed: () => context.go('/prefs'),
        icon: const Icon(Icons.arrow_back),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AvatarHeader(),
          const SizedBox(height: AppSpace.s24),
          AppButton(
            label: guest ? t.switchAccount : t.signOut,
            secondary: true,
            onPressed: () =>
                guest ? _switchAccount(context, ref) : _signOut(context, ref),
          ),
          const SizedBox(height: AppSpace.s12),
          TextButton(
            onPressed: () => closeParentAccount(context, app, settings),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.of(context).danger,
              backgroundColor: Colors.transparent,
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              padding: const EdgeInsets.symmetric(vertical: 8),
            ),
            child: Text(
              t.closeAccount,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                decoration: TextDecoration.underline,
                decorationColor: AppColors.of(context).danger,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class FeedbackPage extends ConsumerStatefulWidget {
  const FeedbackPage({super.key});

  @override
  ConsumerState<FeedbackPage> createState() => _FeedbackPageState();
}

class _FeedbackPageState extends ConsumerState<FeedbackPage> {
  final _text = TextEditingController();
  final _contact = TextEditingController();
  var _busy = false;
  var _saved = false;

  @override
  void dispose() {
    _text.dispose();
    _contact.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final text = _text.text.trim();
    if (text.isEmpty || _busy) return;
    setState(() => _busy = true);
    try {
      await ref.read(appProvider).store.saveFeedback(
        text,
        contact: _contact.text.trim(),
      );
      if (!mounted) return;
      _text.clear();
      _contact.clear();
      setState(() {
        _busy = false;
        _saved = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      showPlatformMessage(context, Copy.of(context).couldNotSave);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Copy.of(context);
    return PageFrame(
      title: t.feedback,
      leading: IconButton(
        tooltip: t.back,
        onPressed: () => context.go('/prefs'),
        icon: const Icon(Icons.arrow_back),
      ),
      body: _saved
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  t.feedbackSaved,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpace.s16),
                AppButton(
                  label: t.feedbackAgain,
                  secondary: true,
                  onPressed: () => setState(() => _saved = false),
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(t.feedbackBody),
                const SizedBox(height: AppSpace.s16),
                TextField(
                  controller: _text,
                  minLines: 5,
                  maxLines: 8,
                  maxLength: 400,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    hintText: t.feedbackHint,
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: AppSpace.s12),
                TextField(
                  controller: _contact,
                  maxLength: 80,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    hintText: t.feedbackContact,
                    counterText: '',
                  ),
                ),
                const SizedBox(height: AppSpace.s16),
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _text,
                  builder: (context, value, _) {
                    final ready = value.text.trim().isNotEmpty;
                    return AppButton(
                      label: t.feedbackSend,
                      busy: _busy,
                      onPressed: ready ? _submit : null,
                    );
                  },
                ),
              ],
            ),
    );
  }
}

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Copy.of(context);
    return PageFrame(
      title: t.aboutUs,
      leading: IconButton(
        tooltip: t.back,
        onPressed: () => context.go('/prefs'),
        icon: const Icon(Icons.arrow_back),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('StepMath', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpace.s8),
          const Text('1.0.0'),
          const SizedBox(height: AppSpace.s16),
          Text(t.aboutBody),
        ],
      ),
    );
  }
}

class FamilyReportPage extends ConsumerStatefulWidget {
  const FamilyReportPage({super.key});

  @override
  ConsumerState<FamilyReportPage> createState() => _FamilyReportPageState();
}

class _FamilyReportPageState extends ConsumerState<FamilyReportPage> {
  var _loading = true;
  String? _error;
  List<({String id, String name, WeeklyReport report})> _rows = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final rows = await ref.read(appProvider).familyReports();
      if (!mounted) return;
      setState(() {
        _rows = rows;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = Copy.of(context).couldNotSave;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Copy.of(context);
    final colors = AppColors.of(context);
    final problems = _rows.fold<int>(
      0,
      (sum, row) => sum + row.report.problems,
    );
    return PageFrame(
      title: t.familyReportTitle,
      banner: _error,
      leading: IconButton(
        tooltip: t.back,
        onPressed: () => context.go('/prefs'),
        icon: const Icon(Icons.arrow_back),
      ),
      body: _loading
          ? const SkeletonBlock()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  t.pick(
                    '最近 7 天共 $problems 题',
                    '$problems problems in the last 7 days',
                  ),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpace.s16),
                if (_rows.isEmpty)
                  Text(t.noChildrenYet)
                else
                  for (final row in _rows)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpace.s12),
                      child: Material(
                        color: colors.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppSpace.rLg),
                          side: BorderSide(color: colors.border),
                        ),
                        child: ListTile(
                          title: Text(row.name),
                          subtitle: Text(
                            t.pick(
                              '${row.report.problems} 题，正确 ${(row.report.accuracy * 100).round()}%',
                              '${row.report.problems} problems, ${(row.report.accuracy * 100).round()}% correct',
                            ),
                          ),
                          trailing: Icon(
                            Icons.chevron_right,
                            color: colors.textMuted,
                          ),
                          onTap: () async {
                            await ref.read(appProvider).enterChild(row.id);
                            if (context.mounted) {
                              context.go('/report/${row.id}?from=me');
                            }
                          },
                        ),
                      ),
                    ),
              ],
            ),
    );
  }
}

String _accountName(DeviceSettings settings, Copy t) {
  if (settings.accountProvider == 'guest') return t.loginMethod('guest');
  final email = settings.accountEmail;
  final name = settings.accountName;
  if (email != null && email.isNotEmpty) return email;
  if (name != null && name.isNotEmpty) return name;
  return t.loginMethod(settings.accountProvider);
}

/// Asks, then deletes every child's practice and mistakes on this device.
Future<void> clearStoredLearning(BuildContext context, WidgetRef ref) async {
  final t = Copy.of(context);
  final yes = await showConfirm(
    context,
    title: t.clearData,
    body: t.clearDataBody,
    confirm: t.clearData,
    cancel: t.cancel,
    destructive: true,
    compact: true,
  );
  if (!yes || !context.mounted) return;
  ref.read(practiceProvider).discard();
  ref.read(speedProvider).discard();
  await ref.read(appProvider).clearLearningRecords();
}

/// Deletes the parent account after a confirm step and the parent code.
Future<void> closeParentAccount(
  BuildContext context,
  AppController app,
  DeviceSettings settings,
) async {
  final t = Copy.of(context);
  final provider = settings.accountProvider;
  final leave = await showConfirm(
    context,
    title: t.closeAccount,
    body: t.deleteAccountBody,
    confirm: t.closeAccount,
    cancel: t.cancel,
    destructive: true,
  );
  if (!leave || !context.mounted) return;
  final ok = await requireParentCode(
    context,
    app,
    title: t.parentCode,
    body: t.deleteAccountCode,
    action: (pin, again) => app.deleteAccount(pin, again: again),
  );
  if (ok) {
    await endProviderSession(provider, revoke: true);
  }
  if (ok && context.mounted) context.go('/sign-in');
}
