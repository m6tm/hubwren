import 'package:local_auth/local_auth.dart';
import 'package:local_auth_android/local_auth_android.dart';
import 'package:local_auth_darwin/local_auth_darwin.dart';

import '../domain/device_auth.dart';

class LocalDeviceAuth implements DeviceAuth {
  LocalDeviceAuth([LocalAuthentication? auth])
    : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  @override
  Future<DeviceAuthOutcome> ask({
    required String title,
    required String reason,
    required String cancel,
  }) async {
    try {
      // Le code du téléphone reste accepté : un doigt mouillé ou un capteur en
      // panne ne doit pas enfermer dehors le propriétaire.
      final granted = await _auth.authenticate(
        localizedReason: reason,
        sensitiveTransaction: false,
        authMessages: [
          AndroidAuthMessages(
            signInTitle: title,
            signInHint: '',
            cancelButton: cancel,
          ),
          const IOSAuthMessages(),
        ],
      );
      return granted ? DeviceAuthOutcome.granted : DeviceAuthOutcome.refused;
    } on LocalAuthException catch (e) {
      return switch (e.code) {
        LocalAuthExceptionCode.noCredentialsSet => DeviceAuthOutcome.notSetUp,
        LocalAuthExceptionCode.temporaryLockout ||
        LocalAuthExceptionCode.biometricLockout =>
          DeviceAuthOutcome.tooManyTries,
        LocalAuthExceptionCode.userCanceled ||
        LocalAuthExceptionCode.systemCanceled ||
        LocalAuthExceptionCode.timeout ||
        LocalAuthExceptionCode.userRequestedFallback =>
          DeviceAuthOutcome.refused,
        _ => DeviceAuthOutcome.failed,
      };
    } on Exception {
      return DeviceAuthOutcome.failed;
    }
  }
}
