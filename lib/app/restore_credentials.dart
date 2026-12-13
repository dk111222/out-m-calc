import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

const _channel = MethodChannel('app.stepmath/restore');

class RestoredGoogleSignIn {
  const RestoredGoogleSignIn({required this.subject, this.name, this.email});

  final String subject;
  final String? name;
  final String? email;
}

bool get _androidPhone => !kIsWeb && Platform.isAndroid;

/// Creates a Play restore key for this Google sign-in. A failure leaves the
/// sign-in on this device as it is.
Future<void> rememberGoogleRestore({
  required String subject,
  String? name,
  String? email,
}) async {
  if (!_androidPhone || subject.isEmpty) return;
  try {
    await _channel.invokeMethod<void>('create', {
      'subject': subject,
      'name': name,
      'email': email,
    });
  } catch (_) {
    // Play services can be missing or backup can be off. Sign-in still stands.
  }
}

/// The Google subject carried to a new Android device, when one is present.
Future<RestoredGoogleSignIn?> readGoogleRestore() async {
  if (!_androidPhone) return null;
  try {
    final value = await _channel.invokeMapMethod<String, String>('read');
    final subject = value?['subject'];
    if (subject == null || subject.isEmpty) return null;
    final name = value?['name'];
    final email = value?['email'];
    return RestoredGoogleSignIn(
      subject: subject,
      name: name == null || name.isEmpty ? null : name,
      email: email == null || email.isEmpty ? null : email,
    );
  } catch (_) {
    return null;
  }
}

/// Drops the restore key. Sign-out and account deletion both call this.
Future<void> clearGoogleRestore() async {
  if (!_androidPhone) return;
  try {
    await _channel.invokeMethod<void>('clear');
  } catch (_) {}
}
