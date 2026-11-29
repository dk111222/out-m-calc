import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../app/providers.dart';
import '../app/theme.dart';
import '../ui/kit.dart';
import '../ui/platform_prompt.dart';

/// The subscription screen opened from photo grading.
class SubscriptionPage extends ConsumerWidget {
  const SubscriptionPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final app = ref.watch(appProvider);
    final active = app.settings.subscriptionActive;
    return PageFrame(
      title: 'Subscription',
      leading: IconButton(
        tooltip: 'Back',
        onPressed: () => context.go(app.childMode ? '/child' : '/adult'),
        icon: const Icon(Icons.arrow_back),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            active
                ? 'Photo grading is unlocked on this device.'
                : 'Photo grading checks a homework photo and saves missed problems into the mistake book.',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(height: 1.5),
          ),
          const SizedBox(height: AppSpace.s16),
          AppButton(
            label: active ? 'Subscription is on' : 'Subscribe',
            onPressed: active
                ? null
                : () async {
                    final error = await app.subscribe();
                    if (!context.mounted) return;
                    if (error != null) {
                      showPlatformMessage(context, error);
                      return;
                    }
                    context.go(app.childMode ? '/child' : '/adult');
                  },
          ),
        ],
      ),
    );
  }
}
