import "../../models/employee_model.dart";
import "../../models/leave_balance.dart";
import "../../models/salary_model.dart";
import "../../models/calendar_notification_models.dart";
import "../../../domain/attendance/attendance_data.dart";

abstract class ApiService {
  Future<String> login(String employeeId, String password);

  /// حذف الحساب من هذا الجهاز (استعادة الوصول عند نسيان كلمة المرور).
  Future<void> deleteAccount(String employeeId);

  Future<void> changePassword({
    required String employeeId,
    required String currentPassword,
    required String newPassword,
  });

  /// إنشاء حساب جديد ببياناته الكاملة.
  Future<void> register(EmployeeModel profile, String password);

  Future<void> updateProfile(EmployeeModel profile);

  Future<AttendanceData?> fetchAttendance(String employeeId, {required int month, required int year});

  Future<void> saveAttendance(String employeeId, {required int month, required int year, required AttendanceData data});

  Future<EmployeeModel> fetchEmployeeProfile(String employeeId);

  Future<LeaveBalance> fetchLeaveBalance(String employeeId);

  Future<String> getPayrollVersion(String employeeId);

  Future<SalaryModel> fetchSalaryDetails(String employeeId, {required int month, required int year});

  Future<List<SalaryModel>> fetchSalaryHistory(String employeeId, {int limitMonths = 12});

  Future<List<CalendarDayModel>> fetchCalendar(String employeeId, {required int month, required int year});

  Future<List<NotificationModel>> fetchNotifications(String employeeId);
}
