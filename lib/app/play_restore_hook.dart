import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'providers.dart';
import 'restore_credentials.dart';

/// After the first frame, creates a key for a Google session already on the
/// device, or opens a session that a new device just received.
class PlayRestoreHook extends ConsumerStatefulWidget {
  const PlayRestoreHook({super.key});

  @override
  ConsumerState<PlayRestoreHook> createState() => _PlayRestoreHookState();
}

class _PlayRestoreHookState extends ConsumerState<PlayRestoreHook> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _sync();
    });
  }

  Future<void> _sync() async {
    if (!mounted) return;
    final app = ref.read(appProvider);
    unawaited(app.restorePlaySubscription());
    final settings = app.settings;
    if (settings.signedIn && settings.accountProvider == 'google') {
      final subject = settings.accountSubject;
      if (subject != null && subject.isNotEmpty) {
        await rememberGoogleRestore(
          subject: subject,
          name: settings.accountName,
          email: settings.accountEmail,
        );
      }
      return;
    }
    if (settings.signedIn) return;
    final existing = settings.accountSubject;
    if (existing != null && existing.isNotEmpty) return;
    final restored = await readGoogleRestore();
    if (!mounted || restored == null) return;
    final current = ref.read(appProvider);
    if (current.settings.signedIn) return;
    await current.signInWithIdentity(
      provider: 'google',
      subject: restored.subject,
      name: restored.name,
      email: restored.email,
    );
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
