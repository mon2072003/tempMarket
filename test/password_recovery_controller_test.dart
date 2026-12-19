import 'package:flutter_test/flutter_test.dart';
import 'package:commerce_multistore_app/core/auth/password_recovery_controller.dart';

void main() {
  group('password recovery redirects', () {
    test('web redirect preserves the hosted app path and marks recovery', () {
      final redirect = passwordResetRedirectUri(
        isWeb: true,
        currentUri: Uri.parse('https://example.com/tempMarket/'),
      );

      expect(
        redirect.toString(),
        'https://example.com/tempMarket/?flow=password-recovery',
      );
      expect(isPasswordRecoveryUri(redirect), isTrue);
    });

    test('native redirect uses the registered app callback', () {
      final redirect = passwordResetRedirectUri(isWeb: false);

      expect(redirect.toString(), 'commerceapp://reset-password');
      expect(isPasswordRecoveryUri(redirect), isTrue);
    });

    test('recognizes a recovery type in the auth callback fragment', () {
      expect(
        isPasswordRecoveryUri(
          Uri.parse(
            'https://example.com/tempMarket/#access_token=token&type=recovery',
          ),
        ),
        isTrue,
      );
    });
  });
}
