import "package:dio/dio.dart";
import "../../../core/security/secure_storage_service.dart";
import "../../models/employee_model.dart";
import "../../models/salary_model.dart";
import "../../models/calendar_notification_models.dart";
import "../../../domain/attendance/attendance_data.dart";
import "api_service.dart";

class DioApiService implements ApiService {
  DioApiService(this._dio);
  final Dio _dio;

  static const String _baseUrl = String.fromEnvironment("API_BASE_URL", defaultValue: "");

  factory DioApiService.create() {
    final dio = Dio(BaseOptions(
      baseUrl: _baseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
    ));

    dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await SecureStorageService.getToken();
        if (token != null) {
          options.headers["Authorization"] = "Bearer $token";
        }
        handler.next(options);
      },
    ));

    return DioApiService(dio);
  }

  @override
  Future<String> login(String employeeId, String password) async {
    final response = await _dio.post("/auth/login", data: {"employee_id": employeeId, "password": password});
    return response.data["token"] as String;
  }

  @override
  Future<void> deleteAccount(String employeeId) async => throw UnsupportedError("deleteAccount is local-only");

  @override
  Future<void> changePassword({required String employeeId, required String currentPassword, required String newPassword}) async {
    await _dio.post("/auth/change-password", data: {
      "employee_id": employeeId,
      "current_password": currentPassword,
      "new_password": newPassword,
    });
  }

  @override
  Future<EmployeeModel> fetchEmployeeProfile(String employeeId) async {
    final response = await _dio.get("/employees/$employeeId");
    return EmployeeModel.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<String> getPayrollVersion(String employeeId) async {
    final response = await _dio.get("/salary/$employeeId/version");
    return response.data["payroll_version"] as String;
  }

  @override
  Future<SalaryModel> fetchSalaryDetails(String employeeId, {required int month, required int year}) async {
    final response = await _dio.get("/salary/$employeeId", queryParameters: {"month": month, "year": year});
    return SalaryModel.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<List<SalaryModel>> fetchSalaryHistory(String employeeId, {int limitMonths = 12}) async {
    final response = await _dio.get("/salary/$employeeId/history", queryParameters: {"limit": limitMonths});
    return (response.data as List).map((e) => SalaryModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  @override
  Future<List<CalendarDayModel>> fetchCalendar(String employeeId, {required int month, required int year}) async {
    final response = await _dio.get("/calendar/$employeeId", queryParameters: {"month": month, "year": year});
    return (response.data as List).map((e) => CalendarDayModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  @override
  Future<List<NotificationModel>> fetchNotifications(String employeeId) async {
    final response = await _dio.get("/notifications/$employeeId");
    return (response.data as List).map((e) => NotificationModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  @override
  Future<void> register(EmployeeModel profile, String password) async {
    await _dio.post("/auth/register", data: {...profile.toJson(), "password": password});
  }

  @override
  Future<void> updateProfile(EmployeeModel profile) async {
    await _dio.put("/employees/${profile.employeeId}", data: profile.toJson());
  }

  @override
  Future<AttendanceData?> fetchAttendance(String employeeId, {required int month, required int year}) async {
    final response = await _dio.get("/attendance/$employeeId", queryParameters: {"month": month, "year": year});
    final data = response.data;
    if (data == null) return null;
    return AttendanceData.fromJson(data as Map<String, dynamic>);
  }

  @override
  Future<void> saveAttendance(String employeeId, {required int month, required int year, required AttendanceData data}) async {
    await _dio.put("/attendance/$employeeId", queryParameters: {"month": month, "year": year}, data: data.toJson());
  }
}
