import "../../core/i18n/app_locale.dart";
import "package:drift/drift.dart" show Value, DoUpdate;
import "../../core/database/app_database.dart";
import "../../core/database/tables.dart";
import "../../core/security/secure_storage_service.dart";
import "../../core/security/biometric_service.dart";
import "../../data/datasources/remote/api_service.dart";
import "../../data/models/employee_model.dart";

enum LoginFailureReason { tooManyAttempts, accountExists, invalidCredentials, noInternetConnection, serverError, biometricNotAvailable, biometricFailed, noSavedSession }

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
      if (message.contains("429")) {
        return LoginResult.failure(LoginFailureReason.tooManyAttempts);
      }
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
    await cacheProfile(profile);
  }

  /// يحفظ الملف الشخصي في القاعدة المحلية (بعد الدخول أو بعد التعديل).
  Future<void> cacheProfile(EmployeeModel profile) async {
    final companion = EmployeesCompanion.insert(
      employeeId: profile.employeeId,
      nationalId: Value(profile.nationalId),
      fullNameAr: profile.fullNameAr,
      fullNameEn: profile.fullNameEn,
      department: profile.department,
      system: profile.system,
      joinDate: profile.joinDate,
      lastSyncedAt: DateTime.now(),
      jobTitle: Value(profile.jobTitle),
      siteType: Value(profile.siteType),
      maritalStatus: Value(profile.maritalStatus),
      basicSalary: Value(profile.basicSalary),
      productivityBonus: Value(profile.productivityBonus),
      areaAllowance: Value(profile.areaAllowance),
      excellenceAllowance: Value(profile.excellenceAllowance),
      annualLeaveDays: Value(profile.annualLeaveDays),
      photoUrl: Value(profile.photoUrl),
    );
    await _db.into(_db.employees).insert(
          companion,
          onConflict: DoUpdate((old) => companion, target: [_db.employees.employeeId]),
        );
  }

  /// إنشاء حساب جديد ثم تسجيل الدخول به مباشرة.
  Future<LoginResult> register({required EmployeeModel profile, required String password}) async {
    try {
      await _api.register(profile, password);
    } on Exception catch (e) {
      if (e.toString().contains("409")) return LoginResult.failure(LoginFailureReason.accountExists);
      return LoginResult.failure(LoginFailureReason.serverError);
    }
    return loginWithPassword(employeeId: profile.employeeId, password: password);
  }

  /// تعديل الملف الشخصي وتحديثه في الخدمة والقاعدة المحلية.
  Future<void> updateProfile(EmployeeModel profile) async {
    await _api.updateProfile(profile);
    await cacheProfile(profile);
  }

  Future<LoginResult> loginWithBiometrics() async {
    final biometricEnabled = await SecureStorageService.isBiometricEnabled();
    if (!biometricEnabled) return LoginResult.failure(LoginFailureReason.biometricNotAvailable);

    final savedToken = await SecureStorageService.getToken();
    final savedEmployeeId = await SecureStorageService.getEmployeeId();
    if (savedToken == null || savedEmployeeId == null) return LoginResult.failure(LoginFailureReason.noSavedSession);

    final deviceSupported = await _biometricService.isDeviceSupported();
    if (!deviceSupported) return LoginResult.failure(LoginFailureReason.biometricNotAvailable);

    final authenticated = await _biometricService.authenticate(reasonAr: "سجّل دخولك ببصمتك للمتابعة إلى حسابك".t);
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
