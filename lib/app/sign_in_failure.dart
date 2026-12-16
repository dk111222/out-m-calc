import 'package:flutter/services.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import '../l10n/copy.dart';

/// Play services are missing, out of date, or switched off.
class GoogleServicesException implements Exception {
  const GoogleServicesException(this.status);

  /// [com.google.android.gms.common.ConnectionResult] code.
  final int status;
}

/// The sentence shown for a failed Google, Apple, or guest sign-in.
String loginFailureMessage(
  Copy copy,
  Object error, {
  required String provider,
}) {
  if (error is GoogleServicesException) {
    return googleServicesMessage(copy, error.status);
  }
  if (error is SignInWithAppleNotSupportedException) {
    return copy.signInAppleUnavailable;
  }
  if (error is SignInWithAppleAuthorizationException) {
    switch (error.code) {
      case AuthorizationErrorCode.canceled:
        return copy.signInCanceled;
      case AuthorizationErrorCode.notHandled:
        return copy.signInAppleUnavailable;
      case AuthorizationErrorCode.notInteractive:
        return copy.signInAppleAccount;
      default:
        return copy.signInAppleFailed;
    }
  }
  if (error is PlatformException) {
    return _platformMessage(copy, error, provider);
  }
  return signInProviderFailed(copy, provider);
}

/// A result string from the session, shown in the page language.
String shownSignInResult(Copy copy, String error, {required String provider}) {
  const zh = Copy('zh');
  const en = Copy('en');
  if (error == zh.accountAlreadyOnDevice ||
      error == en.accountAlreadyOnDevice) {
    return copy.signInAccountExists;
  }
  if (error == zh.couldNotSave || error == en.couldNotSave) {
    return copy.signInSaveFailed;
  }
  if (error == zh.signInFailed || error == en.signInFailed) {
    return copy.signInFailed;
  }
  if (error == zh.signInUnavailable || error == en.signInUnavailable) {
    return copy.signInUnavailable;
  }
  return signInProviderFailed(copy, provider);
}

String signInProviderFailed(Copy copy, String provider) {
  switch (provider) {
    case 'apple':
      return copy.signInAppleFailed;
    case 'guest':
      return copy.signInGuestFailed;
    case 'google':
      return copy.signInGoogleFailed;
    default:
      return copy.signInUnavailable;
  }
}

/// Maps a Play services status to the sentence a parent can act on.
String googleServicesMessage(Copy copy, int status) {
  switch (status) {
    case 1:
    case 9:
    case 19:
      return copy.signInGoogleServicesMissing;
    case 2:
    case 18:
      return copy.signInGoogleServicesOutdated;
    case 3:
      return copy.signInGoogleServicesDisabled;
    case 4:
      return copy.signInGoogleAccount;
    case 7:
      return copy.signInNetwork;
    case 10:
      // DEVELOPER_ERROR: package name / SHA-1 not registered for this install.
      return copy.signInGoogleMisconfigured;
    default:
      return copy.signInGoogleFailed;
  }
}

String _platformMessage(Copy copy, PlatformException error, String provider) {
  switch (error.code) {
    case 'sign_in_canceled':
      return copy.signInCanceled;
    case 'network_error':
      return copy.signInNetwork;
    case 'sign_in_required':
      return copy.signInGoogleAccount;
  }
  final status = _apiStatus(error.message);
  if (status != null) {
    // 10 = DEVELOPER_ERROR, 12500 = SIGN_IN_FAILED (often bad SHA-1 / OAuth).
    if (status == 10 || status == 12500) {
      return copy.signInGoogleMisconfigured;
    }
    final named = googleServicesMessage(copy, status);
    if (status == 1 ||
        status == 2 ||
        status == 3 ||
        status == 4 ||
        status == 7 ||
        status == 9 ||
        status == 18 ||
        status == 19) {
      return named;
    }
    if (provider == 'google') {
      return copy.pick(
        '使用 Google 登录没有完成（错误 $status）。请再试一次。',
        'Google sign-in did not finish (error $status). Please try again.',
      );
    }
  }
  final text = (error.message ?? '').toLowerCase();
  if (text.contains('network')) return copy.signInNetwork;
  if (text.contains('developer_error') ||
      text.contains('apiexception: 10') ||
      text.contains('apiexception: 12500')) {
    return copy.signInGoogleMisconfigured;
  }
  if (text.contains('service_missing') || text.contains('service_invalid')) {
    return copy.signInGoogleServicesMissing;
  }
  if (text.contains('service_disabled')) {
    return copy.signInGoogleServicesDisabled;
  }
  if (text.contains('service_version') || text.contains('service_updating')) {
    return copy.signInGoogleServicesOutdated;
  }
  return signInProviderFailed(copy, provider);
}

int? _apiStatus(String? message) {
  if (message == null) return null;
  final match = RegExp(r'ApiException:\s*(\d+)').firstMatch(message);
  if (match == null) return null;
  return int.tryParse(match.group(1)!);
}
