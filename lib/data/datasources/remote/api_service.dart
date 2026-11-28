import "../../models/employee_model.dart";
import "../../models/salary_model.dart";
import "../../models/calendar_notification_models.dart";

abstract class ApiService {
  Future<String> login(String employeeId, String password);

  Future<void> changePassword({
    required String employeeId,
    required String currentPassword,
    required String newPassword,
  });

  Future<EmployeeModel> fetchEmployeeProfile(String employeeId);

  Future<String> getPayrollVersion(String employeeId);

  Future<SalaryModel> fetchSalaryDetails(String employeeId, {required int month, required int year});

  Future<List<SalaryModel>> fetchSalaryHistory(String employeeId, {int limitMonths = 12});

  Future<List<CalendarDayModel>> fetchCalendar(String employeeId, {required int month, required int year});

  Future<List<NotificationModel>> fetchNotifications(String employeeId);
}
