import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

import '../errors/failures.dart';

/// Low-level wrapper over `local_auth` protecting owner-only operations.
class BiometricService {
  BiometricService({LocalAuthentication? localAuth})
      : _localAuth = localAuth ?? LocalAuthentication();

  final LocalAuthentication _localAuth;

  /// Checks whether device hardware supports biometrics or device credentials.
  Future<bool> isDeviceSupported() async {
    try {
      final supported = await _localAuth.isDeviceSupported();
      final canCheck = await _localAuth.canCheckBiometrics;
      return supported || canCheck;
    } catch (e) {
      throw BiometricFailure(
        message: 'Failed to inspect device biometric capabilities.',
        cause: e,
      );
    }
  }

  /// Authenticates the device owner using biometrics (fingerprint/face) with
  /// device PIN/pattern/password fallback (`biometricOnly: false`) and sticky
  /// foreground persistence (`persistAcrossBackgrounding: true`).
  Future<bool> authenticateOwner({
    String reason = 'Verify your identity to export feedback records.',
  }) async {
    try {
      final supported = await isDeviceSupported();
      if (!supported) {
        throw const BiometricFailure(
          message:
              'Set up a screen lock PIN, password, or biometric in device settings to export CSV.',
          code: 'not_supported',
        );
      }

      final authenticated = await _localAuth.authenticate(
        localizedReason: reason,
        biometricOnly: false,
        sensitiveTransaction: true,
        persistAcrossBackgrounding: true,
      );

      if (!authenticated) {
        throw const BiometricFailure(
          message: 'Owner verification was cancelled or did not match.',
          code: 'auth_failed',
        );
      }

      return true;
    } on BiometricFailure {
      rethrow;
    } on LocalAuthException catch (e) {
      throw BiometricFailure(
        message: _friendlyLocalAuthMessage(e),
        code: e.code.name,
        cause: e,
      );
    } on PlatformException catch (e) {
      throw BiometricFailure(
        message: e.message ?? 'Biometric prompt encountered a platform error.',
        code: e.code,
        cause: e,
      );
    } catch (e) {
      throw BiometricFailure(
        message: 'Unexpected error during biometric verification.',
        cause: e,
      );
    }
  }

  String _friendlyLocalAuthMessage(LocalAuthException e) {
    if (e.description != null && e.description!.trim().isNotEmpty) {
      return e.description!;
    }
    switch (e.code) {
      case LocalAuthExceptionCode.userCanceled:
      case LocalAuthExceptionCode.systemCanceled:
        return 'Authentication was cancelled.';
      case LocalAuthExceptionCode.noCredentialsSet:
      case LocalAuthExceptionCode.noBiometricsEnrolled:
        return 'Set up a device PIN, pattern, password, or biometric in Settings first.';
      case LocalAuthExceptionCode.temporaryLockout:
      case LocalAuthExceptionCode.biometricLockout:
        return 'Too many failed attempts. Unlock with your device PIN/password or try again later.';
      case LocalAuthExceptionCode.timeout:
        return 'Authentication timed out. Please try again.';
      default:
        return 'Owner verification failed (${e.code.name}).';
    }
  }
}
