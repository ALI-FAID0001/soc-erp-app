import "dart:convert";
import "dart:io";

import "package:dio/dio.dart";
import "package:path_provider/path_provider.dart";

import "../../../core/constants/app_config.dart";
import "../../../core/security/secure_storage_service.dart";
import "../../../domain/attendance/attendance_data.dart";
import "../../models/employee_model.dart";
import "local_api_service.dart";

/// نفس منطق الحساب المحلي، لكن الحسابات والملف الشخصي وأيام الحضور تُحفظ في الخادم
/// فتبقى متاحة من أي جهاز. الراتب يُحسب داخل التطبيق بنفس المعادلات.
class ServerApiService extends LocalApiService {
  ServerApiService() : _dio = _createDio();
  final Dio _dio;

  static Dio _createDio() {
    final dio = Dio(BaseOptions(
      baseUrl: AppConfig.apiBaseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 20),
      headers: {"content-type": "application/json"},
    ));
    dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) async {
      final token = await SecureStorageService.getToken();
      if (token != null) options.headers["Authorization"] = "Bearer $token";
      handler.next(options);
    }));
    return dio;
  }

  /// يحوّل أخطاء Dio إلى رسائل يفهمها LoginUseCase (401 / 409 / 429 / Connection).
  Future<T> _call<T>(Future<T> Function() fn) async {
    try {
      return await fn();
    } on DioException catch (e) {
      final code = e.response?.statusCode;
      if (code != null) throw Exception("$code ${e.response?.data}");
      throw Exception("Connection error: ${e.type.name}");
    }
  }

  // ---------- الصورة الشخصية ----------
  Future<String?> _photoToBase64(String? path) async {
    if (path == null || path.isEmpty) return null;
    try {
      final f = File(path);
      if (!await f.exists()) return null;
      return base64Encode(await f.readAsBytes());
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>> _profileForServer(EmployeeModel p) async {
    final json = Map<String, dynamic>.from(p.toJson());
    json.remove("photo_url");
    final b64 = await _photoToBase64(p.photoUrl);
    if (b64 != null) json["photo_b64"] = b64;
    return json;
  }

  Future<void> _materializePhoto(String id, Map<String, dynamic> profile) async {
    final b64 = profile.remove("photo_b64") as String?;
    if (b64 == null || b64.isEmpty) return;
    try {
      final bytes = base64Decode(b64);
      final dir = await getApplicationDocumentsDirectory();
      final file = File("${dir.path}/avatar_srv_${id.trim()}.jpg");
      if (!await file.exists() || await file.length() != bytes.length) await file.writeAsBytes(bytes);
      profile["photo_url"] = file.path;
    } catch (_) {}
  }

  // ---------- حسابات الخادم ----------
  @override
  Map<String, dynamic>? _cache;
  String? _cacheId;
  DateTime _cacheAt = DateTime.fromMillisecondsSinceEpoch(0);

  void _invalidate() => _cache = null;

  Map<String, dynamic> _copy(Map<String, dynamic> m) => jsonDecode(jsonEncode(m)) as Map<String, dynamic>;

  @override
  Future<Map<String, dynamic>?> loadAccount(String id) async {
    if (_cache != null && _cacheId == id && DateTime.now().difference(_cacheAt) < const Duration(seconds: 30)) {
      return _copy(_cache!);
    }
    final fresh = await _fetchAccount(id);
    if (fresh != null) {
      _cache = _copy(fresh);
      _cacheId = id;
      _cacheAt = DateTime.now();
    }
    return fresh;
  }

  Future<Map<String, dynamic>?> _fetchAccount(String id) async {
    try {
      final r = await _dio.get("/account");
      final acct = Map<String, dynamic>.from(r.data as Map);
      final profile = Map<String, dynamic>.from(acct["profile"] as Map);
      await _materializePhoto(id, profile);
      acct["profile"] = profile;
      acct["months"] = Map<String, dynamic>.from((acct["months"] as Map?) ?? {});
      return acct;
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return null;
      final code = e.response?.statusCode;
      if (code != null) throw Exception("$code ${e.response?.data}");
      throw Exception("Connection error: ${e.type.name}");
    }
  }

  @override
  Future<void> saveAccount(String id, Map<String, dynamic> acct) async {
    // يُستدعى فقط من المسارات الأساسية التي تم تجاوزها هنا؛ لا كتابة شاملة على الخادم.
    throw UnsupportedError("Use specific server endpoints");
  }

  @override
  Future<String> login(String employeeId, String password) => _call(() async {
        _invalidate();
        final r = await _dio.post("/auth/login", data: {"employee_id": employeeId.trim(), "password": password});
        return r.data["token"] as String;
      });

  @override
  Future<void> register(EmployeeModel profile, String password) => _call(() async {
        await _dio.post("/auth/register", data: {
          "employee_id": profile.employeeId.trim(),
          "password": password,
          "profile": await _profileForServer(profile),
        });
      });

  @override
  Future<void> changePassword({required String employeeId, required String currentPassword, required String newPassword}) => _call(() async {
        await _dio.post("/auth/change-password", data: {"current_password": currentPassword, "new_password": newPassword});
      });

  @override
  Future<void> deleteAccount(String employeeId) async {
    throw UnsupportedError("Password recovery on the server is done by the administrator");
  }

  @override
  Future<void> updateProfile(EmployeeModel profile) => _call(() async {
        _invalidate();
        await _dio.put("/account/profile", data: {"profile": await _profileForServer(profile)});
      });

  @override
  Future<void> saveAttendance(String employeeId, {required int month, required int year, required AttendanceData data}) => _call(() async {
        _invalidate();
        await _dio.put("/account/attendance", queryParameters: {"month": month, "year": year}, data: data.toJson());
      });
}
