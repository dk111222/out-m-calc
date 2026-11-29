import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../app/theme.dart';

/// Tells a parent that photo grading needs a subscription.
class SubscriptionGuideDialog extends StatelessWidget {
  const SubscriptionGuideDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final cupertino = _ios(context);
    final colors = AppColors.of(context);
    return AlertDialog.adaptive(
      backgroundColor: colors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      title: const Text('Photo grading'),
      content: const Text(
        'Photo grading is a premium feature. Please upgrade your subscription to unlock homework photo grading and auto-sync error collection.',
        style: TextStyle(height: 1.45),
      ),
      actions: [
        if (cupertino) ...[
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            onPressed: () {
              final router = GoRouter.of(context);
              Navigator.pop(context);
              router.go('/subscribe');
            },
            child: const Text('View Subscription'),
          ),
        ] else ...[
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              final router = GoRouter.of(context);
              Navigator.pop(context);
              router.go('/subscribe');
            },
            child: const Text('View Subscription'),
          ),
        ],
      ],
    );
  }
}

Future<void> showSubscriptionGuideDialog(BuildContext context) {
  return showAdaptiveDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) => const SubscriptionGuideDialog(),
  );
}

bool _ios(BuildContext context) {
  final platform = Theme.of(context).platform;
  return platform == TargetPlatform.iOS || platform == TargetPlatform.macOS;
}
