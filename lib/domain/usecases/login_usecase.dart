import "package:drift/drift.dart" show Value, DoUpdate;
import "../../core/database/app_database.dart";
import "../../core/database/tables.dart";
import "../../core/security/secure_storage_service.dart";
import "../../core/security/biometric_service.dart";
import "../../data/datasources/remote/api_service.dart";
import "../../data/models/employee_model.dart";

enum LoginFailureReason { invalidCredentials, noInternetConnection, serverError, biometricNotAvailable, biometricFailed, noSavedSession }

class LoginResult {
  final bool success;
  final String? employeeId;
  final LoginFailureReason? failureReason;

  LoginResult.success(this.employeeId) : success = true, failureReason = null;
  LoginResult.failure(this.failureReason) : success = false, employeeId = null;
}

class LoginUseCase {
  LoginUseCase({required ApiService api, required AppDatabase db, BiometricService? biometricService})
      : _api = api,
        _db = db,
        _biometricService = biometricService ?? BiometricService();

  final ApiService _api;
  final AppDatabase _db;
  final BiometricService _biometricService;

  Future<LoginResult> loginWithPassword({required String employeeId, required String password}) async {
    try {
      final token = await _api.login(employeeId, password);
      await SecureStorageService.saveToken(token);
      await SecureStorageService.saveEmployeeId(employeeId);
      await _cacheEmployeeProfile(employeeId);
      return LoginResult.success(employeeId);
    } on Exception catch (e) {
      final message = e.toString();
      if (message.contains("401") || message.contains("403")) {
        return LoginResult.failure(LoginFailureReason.invalidCredentials);
      }
      if (message.contains("SocketException") || message.contains("timeout") || message.contains("Connection")) {
        return LoginResult.failure(LoginFailureReason.noInternetConnection);
      }
      return LoginResult.failure(LoginFailureReason.serverError);
    }
  }

  Future<void> _cacheEmployeeProfile(String employeeId) async {
    final EmployeeModel profile = await _api.fetchEmployeeProfile(employeeId);
    final companion = EmployeesCompanion.insert(
      employeeId: profile.employeeId,
      nationalId: Value(profile.nationalId),
      fullNameAr: profile.fullNameAr,
      fullNameEn: profile.fullNameEn,
      department: profile.department,
      system: profile.system,
      joinDate: profile.joinDate,
      lastSyncedAt: DateTime.now(),
    );
    await _db.into(_db.employees).insert(
          companion,
          onConflict: DoUpdate((old) => companion, target: [_db.employees.employeeId]),
        );
  }

  Future<LoginResult> loginWithBiometrics() async {
    final biometricEnabled = await SecureStorageService.isBiometricEnabled();
    if (!biometricEnabled) return LoginResult.failure(LoginFailureReason.biometricNotAvailable);

    final savedToken = await SecureStorageService.getToken();
    final savedEmployeeId = await SecureStorageService.getEmployeeId();
    if (savedToken == null || savedEmployeeId == null) return LoginResult.failure(LoginFailureReason.noSavedSession);

    final deviceSupported = await _biometricService.isDeviceSupported();
    if (!deviceSupported) return LoginResult.failure(LoginFailureReason.biometricNotAvailable);

    final authenticated = await _biometricService.authenticate(reasonAr: "سجّل دخولك ببصمتك للمتابعة إلى حسابك");
    if (!authenticated) return LoginResult.failure(LoginFailureReason.biometricFailed);

    return LoginResult.success(savedEmployeeId);
  }

  Future<bool> canOfferBiometricSetup() async {
    final alreadyEnabled = await SecureStorageService.isBiometricEnabled();
    if (alreadyEnabled) return false;
    return _biometricService.isDeviceSupported();
  }

  Future<void> enableBiometricLogin() async {
    await SecureStorageService.setBiometricEnabled(true);
  }
}
