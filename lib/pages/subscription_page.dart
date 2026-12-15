import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app/play_billing.dart';
import '../app/play_plans.dart';
import '../app/providers.dart';
import '../app/theme.dart';
import '../l10n/copy.dart';
import '../ui/gates.dart';
import '../ui/kit.dart';

/// Parent subscription sold through Google Play. Daily practice stays free.
class SubscriptionPage extends ConsumerStatefulWidget {
  const SubscriptionPage({super.key});

  @override
  ConsumerState<SubscriptionPage> createState() => _SubscriptionPageState();
}

class _SubscriptionPageState extends ConsumerState<SubscriptionPage> {
  String? _buying;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(appProvider).openPlayBilling();
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = ref.watch(appProvider);
    final t = Copy.of(context);
    final billing = app.playBillingClient;
    final settled =
        billing?.notice != null || app.settings.subscriptionActive;
    if (_buying != null && settled) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _buying != null) setState(() => _buying = null);
      });
    }
    return PageFrame(
      title: t.subscriptionTitle,
      showTitle: true,
      leading: IconButton(
        tooltip: t.back,
        onPressed: () {
          if (context.canPop()) {
            context.pop();
          } else {
            context.go('/prefs');
          }
        },
        icon: const Icon(Icons.arrow_back),
      ),
      body: app.childMode
          ? _ParentGate(onOpen: _leaveChild)
          : _Plans(
              billing: billing,
              active: app.settings.subscriptionActive,
              buying: _buying,
              onBuy: _buy,
              onRestore: () => billing?.refresh(),
            ),
    );
  }

  Future<void> _leaveChild() async {
    final app = ref.read(appProvider);
    final t = Copy.of(context);
    await requireParentCode(
      context,
      app,
      title: t.parentCode,
      body: t.subscriptionParent,
      action: (pin, again) => app.leaveChild(pin, again: again),
    );
  }

  Future<void> _buy(PlayPlan plan) async {
    final billing = ref.read(appProvider).playBillingClient;
    if (billing == null || _buying != null) return;
    setState(() => _buying = plan.id);
    final started = await billing.buy(plan);
    if (!started && mounted) setState(() => _buying = null);
  }
}

class _ParentGate extends StatelessWidget {
  const _ParentGate({required this.onOpen});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final t = Copy.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(t.subscriptionParent),
        const SizedBox(height: AppSpace.s16),
        AppButton(label: t.parentAccount, onPressed: onOpen),
      ],
    );
  }
}

class _Plans extends StatelessWidget {
  const _Plans({
    required this.billing,
    required this.active,
    required this.buying,
    required this.onBuy,
    required this.onRestore,
  });

  final PlayBilling? billing;
  final bool active;
  final String? buying;
  final Future<void> Function(PlayPlan plan) onBuy;
  final VoidCallback onRestore;

  @override
  Widget build(BuildContext context) {
    final t = Copy.of(context);
    final client = billing;
    final notice = switch (client?.notice) {
      PlayBillingNotice.canceled => t.subscriptionCanceled,
      PlayBillingNotice.pending => t.subscriptionPending,
      PlayBillingNotice.failed => t.subscriptionFailed,
      null => null,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(t.subscriptionBody),
        const SizedBox(height: AppSpace.s16),
        if (active) ...[
          Text(
            t.subscriptionOn,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpace.s12),
          AppButton(
            label: t.subscriptionManage,
            secondary: true,
            onPressed: _manage,
          ),
          const SizedBox(height: AppSpace.s16),
        ],
        if (client == null || !client.ready)
          const Center(child: CircularProgressIndicator())
        else if (!client.available)
          Text(t.subscriptionUnavailable)
        else if (client.plans.isEmpty) ...[
          Text(t.subscriptionMissing),
          if (client.missingIds.isNotEmpty) ...[
            const SizedBox(height: AppSpace.s12),
            Text(
              t.pick(
                'Play 未找到：${client.missingIds.join('、')}。',
                'Play did not find: ${client.missingIds.join(', ')}.',
              ),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ] else
          for (final plan in client.plans) ...[
            Text(
              plan.id == playAnnualProductId ? t.planAnnual : t.planMonthly,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpace.s8),
            Text(_renewal(t, plan)),
            const SizedBox(height: AppSpace.s12),
            AppButton(
              label: t.subscribe,
              busy: buying == plan.id,
              onPressed: buying == null ? () => onBuy(plan) : null,
            ),
            const SizedBox(height: AppSpace.s16),
          ],
        if (notice != null) ...[
          Text(notice),
          const SizedBox(height: AppSpace.s12),
        ],
        AppButton(
          label: t.subscriptionRestore,
          secondary: true,
          onPressed: client == null ? null : onRestore,
        ),
      ],
    );
  }

  String _renewal(Copy t, PlayPlan plan) {
    final period = t.billingPeriodPhrase(plan.period);
    final trial = plan.trialPeriod;
    if (trial == null) return t.subscriptionRenews(plan.price, period);
    return t.subscriptionTrial(t.billingLength(trial), plan.price, period);
  }

  Future<void> _manage() async {
    final uri = Uri.parse(
      'https://play.google.com/store/account/subscriptions?package=com.ga.math',
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}
