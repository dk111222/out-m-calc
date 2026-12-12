import 'dart:io' show Platform;
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../app/platform_auth.dart';
import '../app/providers.dart';
import '../app/sign_in_failure.dart';
import '../app/theme.dart';
import '../domain/core.dart';
import '../l10n/copy.dart';
import '../l10n/trick_zh.dart';
import '../domain/engine.dart';
import '../export/pdfs.dart';
import '../ui/avatars.dart';
import 'me_page.dart';
import '../ui/gates.dart';
import '../ui/kit.dart';

bool _hasAccount(DeviceSettings settings) =>
    settings.accountSubject != null || settings.accountEmail != null;

String parentAccountName(DeviceSettings settings, Copy t) {
  final email = settings.accountEmail;
  final name = settings.accountName;
  if (email != null && email.isNotEmpty) return email;
  if (name != null && name.isNotEmpty) return name;
  if (settings.accountProvider == 'apple') return t.appleAccount;
  if (settings.accountProvider == 'google') return t.googleAccount;
  if (settings.accountProvider == 'guest') return t.localGuest;
  return t.parentAccount;
}

class ParentSignInButton extends ConsumerStatefulWidget {
  const ParentSignInButton({super.key});

  @override
  ConsumerState<ParentSignInButton> createState() => _ParentSignInButtonState();
}

class _ParentSignInButtonState extends ConsumerState<ParentSignInButton> {
  String? _error;
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final t = Copy.of(context);
    final android = Theme.of(context).platform == TargetPlatform.android;
    final apple = Theme.of(context).platform == TargetPlatform.iOS;
    final label = android
        ? t.signInWithGoogle
        : apple
        ? t.signInWithApple
        : t.signInUnavailable;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppButton(
          label: label,
          busy: _busy,
          onPressed: android || apple ? _signIn : null,
        ),
        if (_error != null) ...[
          const SizedBox(height: AppSpace.s12),
          Text(_error!, style: TextStyle(color: AppColors.of(context).danger)),
        ],
      ],
    );
  }

  Future<void> _signIn() async {
    final app = ref.read(appProvider);
    final t = Copy.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final identity = await signInOnThisPhone();
      if (!mounted) return;
      if (identity == null) {
        setState(() => _busy = false);
        return;
      }
      final error = await app.signInWithIdentity(
        provider: identity.provider,
        subject: identity.subject,
        email: identity.email,
        name: identity.name,
      );
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error == null
            ? null
            : shownSignInResult(t, error, provider: identity.provider);
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = loginFailureMessage(
          t,
          error,
          provider: Platform.isAndroid ? 'google' : 'apple',
        );
      });
    }
  }
}

class ErrorTrainingGate extends ConsumerWidget {
  const ErrorTrainingGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final app = ref.watch(appProvider);
    final t = Copy.of(context);
    if (app.childMode) {
      return Text(t.wrongPracticeParent);
    }
    if (app.settings.signedIn && !app.settings.subscriptionActive) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            t.signedInAs(parentAccountName(app.settings, t)),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpace.s8),
          Text(t.wrongPracticeSubscription),
          const SizedBox(height: AppSpace.s16),
          AppButton(label: t.subscribe, onPressed: () => app.subscribe()),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(t.parentAccount, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: AppSpace.s8),
        Text(t.wrongPracticeSignIn),
        const SizedBox(height: AppSpace.s16),
        const ParentSignInButton(),
      ],
    );
  }
}

class ReviewPage extends ConsumerStatefulWidget {
  const ReviewPage({super.key});

  @override
  ConsumerState<ReviewPage> createState() => _ReviewPageState();
}

class _ReviewPageState extends ConsumerState<ReviewPage> {
  bool _loading = true;
  String? _error;
  String? _trickId;
  List<WrongItem> _items = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final app = ref.read(appProvider);
    final id = app.activeLearnerId;
    if (id == null) {
      setState(() => _loading = false);
      return;
    }
    try {
      final items = await app.store.wrongs(id, now: app.clock.now());
      if (!mounted) return;
      setState(() {
        _items = items;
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
    final app = ref.watch(appProvider);
    if (!app.errorTrainingOpen) {
      return PageFrame(
        title: 'Wrong problems',
        banner: app.banner,
        leading: IconButton(
          tooltip: Copy.of(context).back,
          onPressed: () => context.go('/child'),
          icon: const Icon(Icons.arrow_back),
        ),
        body: const ErrorTrainingGate(),
      );
    }
    final open = _items.where((item) => !item.reviewedOk).toList();
    final filtered = _trickId == null
        ? open
        : open.where((item) => item.trickId == _trickId).toList();
    final tricks = open.map((item) => item.trickId).toSet().toList();
    final groups = <String, List<WrongItem>>{};
    for (final item in filtered) {
      final day = formatYmd(item.createdAt.toLocal());
      groups.putIfAbsent(day, () => []).add(item);
    }
    final days = groups.keys.toList()..sort((a, b) => b.compareTo(a));
    final t = Copy.of(context);
    return PageFrame(
      title: t.wrongProblems,
      banner: _error ?? app.banner,
      leading: IconButton(
        tooltip: t.back,
        onPressed: () => context.go('/child'),
        icon: const Icon(Icons.arrow_back),
      ),
      body: _loading
          ? const SkeletonBlock()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (tricks.isNotEmpty)
                  DropdownButton<String?>(
                    isExpanded: true,
                    value: _trickId,
                    hint: Text(t.pick('全部技巧', 'All tricks')),
                    items: [
                      DropdownMenuItem(
                        value: null,
                        child: Text(t.pick('全部技巧', 'All tricks')),
                      ),
                      for (final id in tricks)
                        DropdownMenuItem(
                          value: id,
                          child: Text(
                            app.catalog.byId(id) == null
                                ? id
                                : localizeTrick(app.catalog.byId(id)!, t).title,
                          ),
                        ),
                    ],
                    onChanged: (value) => setState(() => _trickId = value),
                  ),
                const SizedBox(height: AppSpace.s12),
                if (filtered.isEmpty)
                  Text(t.pick('还没有错题', 'No wrong problems yet'))
                else
                  for (final day in days) ...[
                    Text(day, style: Theme.of(context).textTheme.titleMedium),
                    Text(
                      t.pick(
                        '${groups[day]!.length} 题待练',
                        '${groups[day]!.length} to practice',
                      ),
                    ),
                    for (final item in groups[day]!)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(item.prompt),
                        subtitle: Text(
                          t.pick(
                            '你输入了 ${item.userAnswer}。结果是 ${item.correctAnswer}。${item.failedStep == null ? '' : '第 ${item.failedStep} 步。'}',
                            'You entered ${item.userAnswer}. ${item.correctAnswer} is the result.${item.failedStep == null ? '' : ' Step ${item.failedStep}.'}',
                          ),
                        ),
                        trailing: TextButton(
                          onPressed: () async {
                            await ref.read(practiceProvider).startRepair(item);
                            final view = ref.read(practiceProvider).view;
                            if (view != null && context.mounted) {
                              context.go(
                                '/practice/${item.trickId}/${view.phase}',
                              );
                            }
                          },
                          child: Text(t.practice),
                        ),
                      ),
                    const SizedBox(height: AppSpace.s16),
                  ],
              ],
            ),
    );
  }
}

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key, this.child = false});

  final bool child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final app = ref.watch(appProvider);
    final t = Copy.of(context);
    if (!child && app.childMode) {
      return PageFrame(title: t.settings, body: Text(t.parentNeedsThis));
    }
    final settings = app.settings;
    return PageFrame(
      title: child ? t.me : t.settings,
      banner: app.banner,
      leading: child
          ? null
          : IconButton(
              tooltip: t.back,
              onPressed: () => context.go('/child'),
              icon: const Icon(Icons.arrow_back),
            ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (child) const MePage(),
          if (!child) ...[
            Text(t.appearance, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: AppSpace.s8),
            SegmentedButton<String>(
              segments: [
                ButtonSegment(value: 'system', label: Text(t.system)),
                ButtonSegment(value: 'light', label: Text(t.light)),
                ButtonSegment(value: 'dark', label: Text(t.dark)),
              ],
              selected: {settings.themeMode},
              onSelectionChanged: (value) =>
                  app.updateSettings(settings.copyWith(themeMode: value.first)),
            ),
            const SizedBox(height: AppSpace.s16),
            Text(t.textSize, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: AppSpace.s8),
            SegmentedButton<String>(
              segments: [
                ButtonSegment(value: 'small', label: Text(t.small)),
                ButtonSegment(value: 'medium', label: Text(t.medium)),
                ButtonSegment(value: 'large', label: Text(t.large)),
              ],
              selected: {settings.textScale},
              onSelectionChanged: (value) =>
                  app.updateSettings(settings.copyWith(textScale: value.first)),
            ),
          ],
          if (!child) ...[
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(t.soundEffects),
              value: settings.soundEnabled,
              onChanged: (value) =>
                  app.updateSettings(settings.copyWith(soundEnabled: value)),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(t.readProblem),
              value: settings.readAloudEnabled,
              onChanged: (value) => app.updateSettings(
                settings.copyWith(readAloudEnabled: value),
              ),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(Copy.of(context).pick('使用数据', 'Usage numbers')),
              subtitle: Text(
                Copy.of(context).pick(
                  '这一版不会把它们发送到别处。开关只保存你的选择。',
                  'This version does not send them anywhere. The switch only saves your choice.',
                ),
              ),
              value: settings.telemetryEnabled,
              onChanged: (value) => app.updateSettings(
                settings.copyWith(telemetryEnabled: value),
              ),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(Copy.of(context).parentCode),
              subtitle: Text(
                settings.parentPinHash == null
                    ? Copy.of(context).pick('还没设置', 'Not set yet')
                    : Copy.of(
                        context,
                      ).pick('已保存在这台设备上', 'Saved on this device'),
              ),
              onTap: () async {
                if (app.settings.parentPinHash == null) {
                  await requireParentCode(
                    context,
                    app,
                    title: Copy.of(context).parentCode,
                    body: Copy.of(context).setPin,
                    action: (pin, again) => app.submitPin(pin, again: again),
                  );
                  return;
                }
                final ok = await requireParentCode(
                  context,
                  app,
                  title: Copy.of(context).parentCode,
                  body: Copy.of(context).enterCurrentPin,
                  action: (pin, _) => app.submitPin(pin),
                );
                if (!ok || !context.mounted) return;
                await requireParentCode(
                  context,
                  app,
                  title: Copy.of(context).parentCode,
                  body: Copy.of(context).setNewPinBody,
                  create: true,
                  action: (pin, again) => app.setNewPin(pin, again),
                );
              },
            ),
            const SizedBox(height: AppSpace.s16),
            Text(
              t.wrongProblems,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpace.s8),
            Text(
              settings.signedIn
                  ? t.signedInAs(parentAccountName(settings, t))
                  : t.notSignedIn,
            ),
            Text(
              settings.subscriptionActive
                  ? t.subscriptionOn
                  : t.subscriptionRequired,
            ),
            const SizedBox(height: AppSpace.s12),
            if (!settings.signedIn)
              const ParentSignInButton()
            else ...[
              if (!settings.subscriptionActive)
                AppButton(label: t.subscribe, onPressed: () => app.subscribe()),
              const SizedBox(height: AppSpace.s8),
              AppButton(
                label: t.signOut,
                secondary: true,
                onPressed: () async {
                  final provider = settings.accountProvider;
                  await endProviderSession(provider);
                  await app.signOut();
                },
              ),
            ],
            const SizedBox(height: AppSpace.s16),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(t.clearData),
              onTap: () => clearStoredLearning(context, ref),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(t.userAgreement),
              onTap: () => context.push('/terms'),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(t.privacyPolicy),
              onTap: () => context.push('/settings/privacy'),
            ),
            const SizedBox(height: AppSpace.s16),
            Text(
              t.includedOnDevice,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: AppSpace.s16),
            AppButton(
              label: _hasAccount(settings) ? t.deleteAccount : t.deleteAll,
              destructive: true,
              onPressed: () async {
                final hasAccount = _hasAccount(settings);
                final provider = settings.accountProvider;
                final leave = await showConfirm(
                  context,
                  title: hasAccount ? t.deleteAccount : t.deleteAll,
                  body: hasAccount ? t.deleteAccountBody : t.deleteAllBody,
                  confirm: hasAccount ? t.deleteAccount : t.deleteAll,
                  destructive: true,
                );
                if (!leave || !context.mounted) return;
                final ok = await requireParentCode(
                  context,
                  app,
                  title: t.parentCode,
                  body: hasAccount
                      ? t.deleteAccountCode
                      : t.enterPinToDeleteAll,
                  action: (pin, again) => hasAccount
                      ? app.deleteAccount(pin, again: again)
                      : app.wipeAll(pin, again: again),
                );
                if (ok && hasAccount)
                  await endProviderSession(provider, revoke: true);
                if (ok && context.mounted) context.go('/child');
              },
            ),
          ],
        ],
      ),
    );
  }
}

class MeSettingsCard extends ConsumerWidget {
  const MeSettingsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final app = ref.watch(appProvider);
    final settings = app.settings;
    final t = Copy.of(context);
    final colors = AppColors.of(context);
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppSpace.rMd),
        border: Border.all(color: colors.border),
        boxShadow: colors.cardShadow,
      ),
      child: Material(
        type: MaterialType.transparency,
        clipBehavior: Clip.antiAlias,
        borderRadius: BorderRadius.circular(AppSpace.rMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.s16,
                AppSpace.s16,
                AppSpace.s16,
                AppSpace.s4,
              ),
              child: Text(t.settings, style: theme.textTheme.titleMedium),
            ),
            SwitchListTile(
              title: Text(t.soundEffects),
              value: settings.soundEnabled,
              onChanged: (value) =>
                  app.updateSettings(settings.copyWith(soundEnabled: value)),
            ),
            SwitchListTile(
              title: Text(t.readProblem),
              value: settings.readAloudEnabled,
              onChanged: (value) => app.updateSettings(
                settings.copyWith(readAloudEnabled: value),
              ),
            ),
            ListTile(
              title: Text(t.userAgreement),
              trailing: Icon(Icons.chevron_right, color: colors.textMuted),
              onTap: () => context.push('/terms'),
            ),
            ListTile(
              title: Text(t.privacyAgreement),
              trailing: Icon(Icons.chevron_right, color: colors.textMuted),
              onTap: () => context.push('/settings/privacy'),
            ),
            if (settings.signedIn) ...[
              ListTile(
                title: Text(t.signOut),
                onTap: () async {
                  final provider = settings.accountProvider;
                  await endProviderSession(provider);
                  await app.signOut();
                  if (context.mounted) context.go('/sign-in');
                },
              ),
              ListTile(
                title: Text(
                  t.closeAccount,
                  style: TextStyle(color: colors.danger),
                ),
                onTap: () => closeParentAccount(context, app, settings),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class AccountHomeCard extends ConsumerWidget {
  const AccountHomeCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final app = ref.watch(appProvider);
    final t = Copy.of(context);
    final settings = app.settings;
    final signedIn = settings.signedIn;
    final colors = AppColors.of(context);
    final theme = Theme.of(context);
    final title = signedIn
        ? parentAccountName(settings, t)
        : t.notSignedInTitle;
    final detail = signedIn ? _signedInLine(settings, t) : t.tapToSignIn;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppSpace.rMd),
        border: Border.all(color: colors.border),
        boxShadow: colors.cardShadow,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppSpace.rMd),
          onTap: signedIn ? null : () => context.go('/sign-in'),
          child: Padding(
            padding: const EdgeInsets.all(AppSpace.s16),
            child: Row(
              children: [
                const _DefaultAvatar(),
                const SizedBox(width: AppSpace.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: theme.textTheme.titleMedium),
                      const SizedBox(height: AppSpace.s4),
                      Text(
                        detail,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                if (!signedIn) ...[
                  Text(
                    t.signIn,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.accent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Icon(Icons.chevron_right, color: colors.textMuted),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _signedInLine(DeviceSettings settings, Copy t) {
    final who = parentAccountName(settings, t);
    final provider = switch (settings.accountProvider) {
      'google' => t.googleAccount,
      'apple' => t.appleAccount,
      'guest' => t.localGuest,
      _ => t.parentAccount,
    };
    if (who == provider) return t.signedInLabel;
    return '${t.signedInLabel} · $provider';
  }
}

class _DefaultAvatar extends StatelessWidget {
  const _DefaultAvatar();

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return CircleAvatar(
      radius: 28,
      backgroundColor: colors.sunken,
      child: Icon(Icons.person, size: 32, color: colors.textMuted),
    );
  }
}

class TermsPage extends StatelessWidget {
  const TermsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final from = GoRouterState.of(context).uri.queryParameters['from'];
    return _PolicyWebPage(
      title: Copy.of(context).userAgreement,
      url: 'https://sumlet.tv95271.top/terms.html',
      fallback: from == 'sign-in'
          ? '/sign-in'
          : from == 'settings'
          ? '/settings'
          : '/prefs',
    );
  }
}

class PrivacyPage extends StatelessWidget {
  const PrivacyPage({super.key});

  @override
  Widget build(BuildContext context) {
    final from = GoRouterState.of(context).uri.queryParameters['from'];
    return _PolicyWebPage(
      title: Copy.of(context).privacyPolicy,
      url: 'https://sumlet.tv95271.top/privacy.html',
      fallback: from == 'sign-in'
          ? '/sign-in'
          : from == 'me'
          ? '/prefs'
          : '/settings',
    );
  }
}

class _PolicyWebPage extends StatefulWidget {
  const _PolicyWebPage({
    required this.title,
    required this.url,
    required this.fallback,
  });

  final String title;
  final String url;
  final String fallback;

  @override
  State<_PolicyWebPage> createState() => _PolicyWebPageState();
}

class _PolicyWebPageState extends State<_PolicyWebPage> {
  WebViewController? _controller;
  var _loading = true;
  var _failed = false;
  var _closing = false;
  var _dragX = 0.0;

  void _close() {
    if (_closing || !mounted) return;
    _closing = true;
    if (context.canPop()) {
      context.pop();
      return;
    }
    context.go(widget.fallback);
  }

  @override
  void initState() {
    super.initState();
    if (WebViewPlatform.instance == null) {
      _loading = false;
      return;
    }
    final controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.disabled)
      ..setBackgroundColor(const Color(0xFFFFF6D8))
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) {
            if (!mounted || _failed) return;
            setState(() => _loading = false);
          },
          onWebResourceError: (error) {
            if (error.isForMainFrame == false || !mounted) return;
            setState(() {
              _loading = false;
              _failed = true;
            });
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.url));
    _controller = controller;
  }

  void _reload() {
    final controller = _controller;
    if (controller == null) return;
    setState(() {
      _loading = true;
      _failed = false;
    });
    controller.loadRequest(Uri.parse(widget.url));
  }

  @override
  Widget build(BuildContext context) {
    final t = Copy.of(context);
    final controller = _controller;
    return Stack(
      children: [
        PageFrame(
          title: widget.title,
          scroll: false,
          padding: EdgeInsets.zero,
          leading: IconButton(
            tooltip: t.back,
            onPressed: _close,
            icon: const Icon(Icons.arrow_back),
          ),
          body: controller == null
              ? const SizedBox.expand()
              : Stack(
                  children: [
                    WebViewWidget(
                      controller: controller,
                      gestureRecognizers:
                          <Factory<OneSequenceGestureRecognizer>>{
                            Factory<VerticalDragGestureRecognizer>(
                              () => VerticalDragGestureRecognizer(),
                            ),
                            Factory<TapGestureRecognizer>(
                              () => TapGestureRecognizer(),
                            ),
                          },
                    ),
                    if (_failed)
                      ColoredBox(
                        color: AppColors.of(context).bg,
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpace.s16),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  t.signInNetwork,
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: AppSpace.s12),
                                AppButton(
                                  label: t.tryAgain,
                                  onPressed: _reload,
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    else if (_loading)
                      const Center(child: CircularProgressIndicator()),
                  ],
                ),
        ),
        Positioned(
          left: 0,
          top: 0,
          bottom: 0,
          width: 28,
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onHorizontalDragStart: (_) => _dragX = 0,
            onHorizontalDragUpdate: (details) => _dragX += details.delta.dx,
            onHorizontalDragEnd: (details) {
              final velocity = details.primaryVelocity ?? 0;
              if (_dragX > 64 || velocity > 400) _close();
            },
          ),
        ),
      ],
    );
  }
}

class ReportPage extends ConsumerStatefulWidget {
  const ReportPage({super.key, required this.learnerId});

  final String learnerId;

  @override
  ConsumerState<ReportPage> createState() => _ReportPageState();
}

class _ReportPageState extends ConsumerState<ReportPage> {
  bool _loading = true;
  String? _error;
  WeeklyReport? _report;
  List<Certificate> _certificates = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final app = ref.read(appProvider);
    try {
      final attempts = await app.store.attempts(widget.learnerId);
      final rounds = await app.store.speeds(widget.learnerId);
      final mastery = await app.store.masteries(widget.learnerId);
      final certificates = await app.store.certificates(widget.learnerId);
      if (!mounted) return;
      setState(() {
        _report = buildWeeklyReport(
          today: app.clock.today,
          attempts: attempts,
          rounds: rounds,
          mastery: mastery,
        );
        _certificates = certificates;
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
    final app = ref.watch(appProvider);
    final learner = app.learnerById(widget.learnerId);
    final report = _report;
    final t = Copy.of(context);
    final fromMe =
        GoRouterState.of(context).uri.queryParameters['from'] == 'me';
    return PageFrame(
      title: t.pick('最近 7 天', 'Last 7 days'),
      banner: _error,
      leading: IconButton(
        tooltip: t.back,
        onPressed: () => context.go(fromMe ? '/prefs' : '/child'),
        icon: const Icon(Icons.arrow_back),
      ),
      body: _loading || report == null
          ? const SkeletonBlock()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (learner != null) ...[
                      ChildAvatar(id: learner.avatar, size: 40),
                      const SizedBox(width: AppSpace.s12),
                    ],
                    Expanded(
                      child: Text(
                        learner?.displayName ?? t.learnerStem,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.s12),
                if (report.problems == 0 && report.days == 0)
                  Text(t.pick('最近 7 天没有练习。', 'No practice in the last 7 days.'))
                else ...[
                  Text(
                    t.pick(
                      '练习天数：${report.days}',
                      'Days practiced: ${report.days}',
                    ),
                  ),
                  Text(
                    t.pick(
                      '题数：${report.problems}',
                      'Problems: ${report.problems}',
                    ),
                  ),
                  Text(
                    t.pick(
                      '正确：${(report.accuracy * 100).round()}%',
                      'Correct: ${(report.accuracy * 100).round()}%',
                    ),
                  ),
                  Text(
                    t.pick(
                      '新掌握：${report.newMastered}',
                      'New mastered: ${report.newMastered}',
                    ),
                  ),
                  Text(
                    report.mostMissedStep == null
                        ? t.pick('没有特别容易错的步骤。', 'No missed step stood out.')
                        : t.pick(
                            '最容易错的步骤：${report.mostMissedStep}（${report.missedStepCount}）',
                            'Most missed step: ${report.mostMissedStep} (${report.missedStepCount})',
                          ),
                  ),
                  if (report.correctPerMinute != null)
                    Text(
                      t.pick(
                        '速度：每分钟 ${report.correctPerMinute!.toStringAsFixed(1)} 题正确',
                        'Speed: ${report.correctPerMinute!.toStringAsFixed(1)} correct per minute',
                      ),
                    ),
                ],
                const SizedBox(height: AppSpace.s24),
                Text(
                  Copy.of(context).pick('奖状', 'Certificate'),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                if (_certificates.isEmpty)
                  Text(
                    Copy.of(context).pick(
                      '掌握一个技巧，或速算刷新最好成绩后，会出现奖状。',
                      'A certificate appears after a trick is mastered or a speed best is set.',
                    ),
                  )
                else
                  for (final certificate in _certificates)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(certificate.title),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.go(
                        '/export/certificate?learner=${learner?.id}&id=${certificate.id}',
                      ),
                    ),
              ],
            ),
    );
  }
}

class WorksheetPage extends ConsumerStatefulWidget {
  const WorksheetPage({super.key, required this.trickId});

  final String trickId;

  @override
  ConsumerState<WorksheetPage> createState() => _WorksheetPageState();
}

class _WorksheetPageState extends ConsumerState<WorksheetPage> {
  String? _error;
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final app = ref.watch(appProvider);
    final trick = app.catalog.byId(widget.trickId);
    if (app.childMode) {
      return PageFrame(
        title: Copy.of(context).worksheet,
        body: Text(Copy.of(context).parentNeedsThis),
      );
    }
    if (!app.settings.printUnlocked) {
      return PageFrame(
        title: Copy.of(context).worksheet,
        body: Text(
          Copy.of(context).pick(
            '练习页留在这台设备上。这台设备还没打开打印。',
            'Worksheets stay on this device. Printing is turned off until it is included for this device.',
          ),
        ),
      );
    }
    if (trick == null || !trick.ready) {
      return PageFrame(
        title: Copy.of(context).worksheet,
        body: Text(Copy.of(context).notReady),
      );
    }
    return PageFrame(
      title: Copy.of(context).worksheet,
      banner: _error,
      leading: IconButton(
        tooltip: Copy.of(context).back,
        onPressed: () => context.go(
          '/tricks/${widget.trickId}?learner=${app.activeLearnerId ?? ''}',
        ),
        icon: const Icon(Icons.arrow_back),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            localizeTrick(trick, Copy.of(context)).title,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpace.s8),
          Text(
            Copy.of(context).pick(
              '一个技巧、步骤、20 道题，以及答案页。',
              'One trick, the steps, 20 problems, and an answer page.',
            ),
          ),
          const SizedBox(height: AppSpace.s16),
          AppButton(
            label: Copy.of(context).pick('打开打印预览', 'Open print preview'),
            busy: _busy,
            onPressed: () async {
              setState(() {
                _busy = true;
                _error = null;
              });
              try {
                final problems = _twenty(trick.id);
                final regular = await rootBundle.load(
                  'assets/fonts/SourceSans3-Regular.ttf',
                );
                final bold = await rootBundle.load(
                  'assets/fonts/SourceSans3-Semibold.ttf',
                );
                final bytes = await buildWorksheet(
                  trick: trick,
                  problems: problems,
                  regular: regular,
                  bold: bold,
                );
                await Printing.layoutPdf(
                  onLayout: (_) async => bytes,
                  name: 'stepmath-${trick.id}.pdf',
                );
              } catch (_) {
                if (mounted)
                  setState(() => _error = Copy.of(context).couldNotSave);
              } finally {
                if (mounted) setState(() => _busy = false);
              }
            },
          ),
        ],
      ),
    );
  }

  List<Problem> _twenty(String trickId) {
    final rng = Random();
    final problems = <Problem>[];
    final seen = <String>{};
    var guard = 0;
    while (problems.length < 20 && guard < 80) {
      guard += 1;
      final problem = generateTrick(trickId, standard: true, rng: rng);
      if (seen.add(shownQuestion(problem))) problems.add(problem);
    }
    return problems;
  }
}

class CertificatePage extends ConsumerStatefulWidget {
  const CertificatePage({super.key, required this.learnerId, required this.id});

  final String learnerId;
  final String id;

  @override
  ConsumerState<CertificatePage> createState() => _CertificatePageState();
}

class _CertificatePageState extends ConsumerState<CertificatePage> {
  String? _error;
  bool _busy = false;
  Certificate? _certificate;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final rows = await ref
        .read(appProvider)
        .store
        .certificates(widget.learnerId);
    if (!mounted) return;
    setState(() {
      for (final row in rows) {
        if (row.id == widget.id) _certificate = row;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = ref.watch(appProvider);
    final learner = app.learnerById(widget.learnerId);
    final certificate = _certificate;
    if (!app.settings.printUnlocked) {
      return PageFrame(
        title: Copy.of(context).pick('奖状', 'Certificate'),
        body: Text(
          Copy.of(context).pick(
            '奖状留在这台设备上。这台设备还没打开打印。',
            'Certificates stay on this device. Printing is turned off until it is included for this device.',
          ),
        ),
      );
    }
    return PageFrame(
      title: Copy.of(context).pick('奖状', 'Certificate'),
      banner: _error,
      leading: IconButton(
        tooltip: Copy.of(context).back,
        onPressed: () => context.go('/report/${widget.learnerId}'),
        icon: const Icon(Icons.arrow_back),
      ),
      body: certificate == null
          ? Text(
              Copy.of(
                context,
              ).pick('这台设备上没有这张奖状。', 'That certificate is not on this device.'),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  certificate.title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpace.s8),
                Text(learner?.displayName ?? 'Learner'),
                const SizedBox(height: AppSpace.s16),
                AppButton(
                  label: Copy.of(context).pick('打开打印预览', 'Open print preview'),
                  busy: _busy,
                  onPressed: () async {
                    setState(() => _busy = true);
                    try {
                      final regular = await rootBundle.load(
                        'assets/fonts/SourceSans3-Regular.ttf',
                      );
                      final bold = await rootBundle.load(
                        'assets/fonts/SourceSans3-Semibold.ttf',
                      );
                      final bytes = await buildCertificate(
                        learnerName: learner?.displayName ?? 'Learner',
                        title: certificate.title,
                        dateLabel: DateFormat.yMMMd().format(
                          certificate.issuedAt.toLocal(),
                        ),
                        regular: regular,
                        bold: bold,
                      );
                      await Printing.layoutPdf(
                        onLayout: (_) async => bytes,
                        name: 'stepmath-certificate.pdf',
                      );
                    } catch (_) {
                      if (mounted) {
                        setState(() => _error = Copy.of(context).couldNotSave);
                      }
                    } finally {
                      if (mounted) setState(() => _busy = false);
                    }
                  },
                ),
              ],
            ),
    );
  }
}
