import "../../core/i18n/app_locale.dart";
import "package:local_auth/local_auth.dart";

class BiometricService {
  final LocalAuthentication _auth = LocalAuthentication();

  Future<bool> isDeviceSupported() async {
    try {
      final canCheck = await _auth.canCheckBiometrics;
      final isSupported = await _auth.isDeviceSupported();
      return canCheck && isSupported;
    } catch (_) {
      return false;
    }
  }

  Future<bool> authenticate({String? reasonAr}) async {
    try {
      return await _auth.authenticate(
        localizedReason: reasonAr ?? "سجّل دخولك للمتابعة".t,
        options: const AuthenticationOptions(biometricOnly: true, stickyAuth: true),
      );
    } catch (_) {
      return false;
    }
  }
}
