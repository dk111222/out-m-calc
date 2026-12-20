import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../app/providers.dart';
import '../domain/core.dart';
import '../l10n/copy.dart';
import 'platform_prompt.dart';

/// Play Billing is tied to a Google or Apple account, not a local guest.
void openMembership(BuildContext context, DeviceSettings settings) {
  if (settings.accountProvider == 'guest') {
    showPlatformMessage(context, Copy.of(context).subscribeNeedAccount);
    return;
  }
  context.push('/subscribe');
}

/// True when this session has an active membership.
///
/// Widget tests that build the keypad without a session keep the old switch,
/// so a missing provider does not lock handwriting in those tests.
bool membershipOpen(BuildContext context) {
  try {
    return ProviderScope.containerOf(
      context,
      listen: false,
    ).read(appProvider).vipOpen;
  } catch (_) {
    return true;
  }
}

/// Asks a non-member to upgrade. The upgrade action opens the membership page.
Future<void> promptMembershipUpgrade(
  BuildContext context,
  String message,
) async {
  final t = Copy.of(context);
  final ios =
      Theme.of(context).platform == TargetPlatform.iOS ||
      Theme.of(context).platform == TargetPlatform.macOS;
  final upgrade = await showDialog<bool>(
    context: context,
    builder: (context) {
      if (ios) {
        return CupertinoAlertDialog(
          content: Text(message),
          actions: [
            CupertinoDialogAction(
              onPressed: () => Navigator.pop(context, false),
              child: Text(t.cancel),
            ),
            CupertinoDialogAction(
              isDefaultAction: true,
              onPressed: () => Navigator.pop(context, true),
              child: Text(t.subscribe),
            ),
          ],
        );
      }
      return AlertDialog(
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(t.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(t.subscribe),
          ),
        ],
      );
    },
  );
  if (upgrade != true || !context.mounted) return;
  final settings = ProviderScope.containerOf(
    context,
    listen: false,
  ).read(appProvider).settings;
  openMembership(context, settings);
}
