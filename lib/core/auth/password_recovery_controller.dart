import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _recoveryFlowParameter = 'flow';
const _recoveryFlowValue = 'password-recovery';
const _verificationFlowValue = 'account-verification';

enum AccountVerificationResult { none, success, error }

Uri passwordResetRedirectUri({required bool isWeb, Uri? currentUri}) {
  if (!isWeb) return Uri.parse('commerceapp://reset-password');

  final uri = currentUri ?? Uri.base;
  final query = Map<String, String>.of(uri.queryParameters)
    ..[_recoveryFlowParameter] = _recoveryFlowValue;
  return uri.replace(queryParameters: query).removeFragment();
}

Uri accountVerificationRedirectUri({required bool isWeb, Uri? currentUri}) {
  if (!isWeb) return Uri.parse('commerceapp://verify-account');

  final uri = currentUri ?? Uri.base;
  final query = Map<String, String>.of(uri.queryParameters)
    ..[_recoveryFlowParameter] = _verificationFlowValue;
  return uri.replace(queryParameters: query).removeFragment();
}

bool isPasswordRecoveryUri(Uri uri) {
  if (uri.scheme == 'commerceapp' && uri.host == 'reset-password') {
    return true;
  }

  if (uri.queryParameters[_recoveryFlowParameter] == _recoveryFlowValue) {
    return true;
  }

  try {
    return Uri.splitQueryString(uri.fragment)['type'] == 'recovery';
  } on FormatException {
    return false;
  }
}

class PasswordRecoveryController extends ChangeNotifier {
  bool _isRecoveryPending = false;
  AccountVerificationResult _verificationResult =
      AccountVerificationResult.none;
  StreamSubscription<AuthState>? _subscription;

  bool get isRecoveryPending => _isRecoveryPending;
  AccountVerificationResult get verificationResult => _verificationResult;

  void inspectInitialUri(Uri uri) {
    if (isPasswordRecoveryUri(uri)) {
      _activate();
    } else if (isAccountVerificationUri(uri)) {
      _verificationResult = isAuthErrorUri(uri)
          ? AccountVerificationResult.error
          : AccountVerificationResult.success;
    }
  }

  void listenTo(Stream<AuthState> authChanges) {
    _subscription?.cancel();
    _subscription = authChanges.listen((state) {
      if (state.event == AuthChangeEvent.passwordRecovery) _activate();
    }, onError: (Object error, StackTrace stackTrace) {});
  }

  void complete() {
    if (!_isRecoveryPending) return;
    _isRecoveryPending = false;
    notifyListeners();
  }

  void clearVerificationResult() {
    if (_verificationResult == AccountVerificationResult.none) return;
    _verificationResult = AccountVerificationResult.none;
    notifyListeners();
  }

  void _activate() {
    if (_isRecoveryPending) return;
    _isRecoveryPending = true;
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}

bool isAccountVerificationUri(Uri uri) {
  if (uri.scheme == 'commerceapp' && uri.host == 'verify-account') {
    return true;
  }
  return uri.queryParameters[_recoveryFlowParameter] == _verificationFlowValue;
}

bool isAuthErrorUri(Uri uri) {
  final values = <String, String>{
    ...uri.queryParameters,
    ...Uri.splitQueryString(uri.fragment),
  };
  return values.containsKey('error') || values.containsKey('error_code');
}
