import "dart:convert";
import "dart:math";
import "package:flutter_secure_storage/flutter_secure_storage.dart";

class SecureStorageService {
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
  );

  static const _kDbKeyName = "db_encryption_key";
  static const _kToken = "auth_token";
  static const _kEmployeeId = "employee_id";
  static const _kBiometricEnabled = "biometric_enabled";

  static Future<String> getOrCreateDatabaseKey() async {
    final existing = await _storage.read(key: _kDbKeyName);
    if (existing != null) return existing;
    final key = _generateRandomKey();
    await _storage.write(key: _kDbKeyName, value: key);
    return key;
  }

  static String _generateRandomKey({int length = 32}) {
    final rand = Random.secure();
    final bytes = List<int>.generate(length, (_) => rand.nextInt(256));
    return base64UrlEncode(bytes);
  }

  static Future<void> saveToken(String token) => _storage.write(key: _kToken, value: token);
  static Future<String?> getToken() => _storage.read(key: _kToken);

  static Future<void> saveEmployeeId(String id) => _storage.write(key: _kEmployeeId, value: id);
  static Future<String?> getEmployeeId() => _storage.read(key: _kEmployeeId);

  static Future<void> setBiometricEnabled(bool enabled) =>
      _storage.write(key: _kBiometricEnabled, value: enabled.toString());

  static Future<bool> isBiometricEnabled() async {
    final value = await _storage.read(key: _kBiometricEnabled);
    return value == "true";
  }

  static Future<void> setNotificationsEnabled(bool enabled) =>
      _storage.write(key: "notifications_enabled", value: enabled.toString());

  static Future<bool> isNotificationsEnabled() async {
    final value = await _storage.read(key: "notifications_enabled");
    return value != "false";
  }

  static Future<String?> readValue(String key) async {
    try {
      return await _storage.read(key: key);
    } catch (_) {
      return null;
    }
  }

  static Future<void> writeValue(String key, String value) => _storage.write(key: key, value: value);
  static Future<void> deleteValue(String key) => _storage.delete(key: key);

  static Future<void> clearSession() async {
    await _storage.delete(key: _kToken);
    await _storage.delete(key: _kEmployeeId);
  }

  static Future<void> clearAllIncludingDatabaseKey() async {
    await _storage.deleteAll();
  }
}
