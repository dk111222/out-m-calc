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
      ref.read(appProvider).restorePlaySubscription();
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
      scroll: false,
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
          : app.settings.accountProvider == 'guest'
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(t.subscribeNeedAccount),
                const SizedBox(height: AppSpace.s16),
                AppButton(
                  label: t.signIn,
                  onPressed: () => context.go('/account'),
                ),
              ],
            )
          : LayoutBuilder(
              builder: (context, constraints) {
                return Align(
                  alignment: Alignment.topCenter,
                  child: SizedBox(
                    width: constraints.maxWidth.clamp(0, AppSpace.column),
                    height: constraints.maxHeight,
                    child: _Plans(
                      billing: billing,
                      active: app.settings.subscriptionActive,
                      buying: _buying,
                      onBuy: _buy,
                    ),
                  ),
                );
              },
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
    final app = ref.read(appProvider);
    if (_buying != null) return;
    setState(() => _buying = plan.id);
    await app.restorePlaySubscription();
    if (!mounted) return;
    final billing = app.playBillingClient;
    if (billing == null) {
      setState(() => _buying = null);
      return;
    }
    if (app.settings.subscriptionActive &&
        billing.owned?.productID == plan.id) {
      setState(() => _buying = null);
      return;
    }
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

class _Plans extends StatefulWidget {
  const _Plans({
    required this.billing,
    required this.active,
    required this.buying,
    required this.onBuy,
  });

  final PlayBilling? billing;
  final bool active;
  final String? buying;
  final Future<void> Function(PlayPlan plan) onBuy;

  @override
  State<_Plans> createState() => _PlansState();
}

class _PlansState extends State<_Plans> {
  String _selected = playMonthlyProductId;

  PlayPlan? _plan(String id) {
    for (final plan in widget.billing?.plans ?? const <PlayPlan>[]) {
      if (plan.id == id) return plan;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final t = Copy.of(context);
    final client = widget.billing;
    final notice = switch (client?.notice) {
      PlayBillingNotice.canceled => t.subscriptionCanceled,
      PlayBillingNotice.pending => t.subscriptionPending,
      PlayBillingNotice.failed => t.subscriptionFailed,
      null => null,
    };
    final loading = client == null || !client.ready;
    final blocked = !loading && (!client.available || client.plans.isEmpty);
    final selected = _plan(_selected);
    final hintStyle = Theme.of(context).textTheme.bodyMedium;
    Widget hint(String text, {TextStyle? style}) {
      return Text(
        text,
        textAlign: TextAlign.center,
        style: style ?? hintStyle,
      );
    }

    final top = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        hint(t.subscriptionBody),
        if (widget.active) ...[
          const SizedBox(height: AppSpace.s12),
          hint(
            t.subscriptionOn,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpace.s12),
          AppButton(
            label: t.subscriptionManage,
            secondary: true,
            onPressed: _manage,
          ),
        ],
      ],
    );

    final middle = loading
        ? const Center(child: CircularProgressIndicator())
        : Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _PlanCard(
                      title: t.planMonthly,
                      price: _plan(playMonthlyProductId)?.price,
                      fill: AppColors.of(context).peach,
                      selected: _selected == playMonthlyProductId,
                      onTap: () =>
                          setState(() => _selected = playMonthlyProductId),
                    ),
                  ),
                  const SizedBox(width: AppSpace.s12),
                  Expanded(
                    child: _PlanCard(
                      title: t.planAnnual,
                      price: _plan(playAnnualProductId)?.price,
                      fill: AppColors.of(context).sky,
                      selected: _selected == playAnnualProductId,
                      onTap: () =>
                          setState(() => _selected = playAnnualProductId),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.s16),
              AppButton(
                label: blocked
                    ? t.subscriptionRegionBlocked
                    : t.subscriptionPay,
                busy: widget.buying == _selected,
                onPressed: blocked || selected == null || widget.buying != null
                    ? null
                    : () => widget.onBuy(selected),
              ),
            ],
          );

    return Column(
      children: [
        Expanded(child: Center(child: top)),
        middle,
        Expanded(
          child: Align(
            alignment: Alignment.bottomCenter,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (notice != null) ...[
                  hint(notice),
                  const SizedBox(height: AppSpace.s12),
                ],
                hint(
                  t.subscriptionPayNote,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: AppSpace.s8),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _manage() async {
    final uri = Uri.parse(
      'https://play.google.com/store/account/subscriptions?package=com.ga.math',
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.title,
    required this.price,
    required this.fill,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String? price;
  final Color fill;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final theme = Theme.of(context);
    return Material(
      color: fill,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpace.rLg),
        side: BorderSide(
          color: selected ? colors.accentInk : colors.border.withValues(alpha: 0.4),
          width: selected ? 3 : 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpace.rLg),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.s16,
            vertical: AppSpace.s24,
          ),
          child: SizedBox(
            width: double.infinity,
            child: Column(
              children: [
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpace.s8),
                Text(
                  price ?? '--',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
