import "../../models/employee_model.dart";
import "../../models/leave_balance.dart";
import "../../models/salary_model.dart";
import "../../models/calendar_notification_models.dart";
import "../../../domain/attendance/attendance_data.dart";
import "api_service.dart";

/// بيانات تجريبية بالكامل — لا تتصل بأي سيرفر.
/// بيانات الدخول: رقم الموظف 1001 / كلمة المرور 123456
class MockApiService implements ApiService {
  // ملاحظة: خدمة التجربة تُستخدم فقط كبيانات الحساب التجريبي داخل LocalApiService.
  static const demoEmployeeId = "1001";
  static const demoPassword = "123456";

  Future<void> _simulateDelay([int ms = 400]) => Future.delayed(Duration(milliseconds: ms));

  @override
  Future<String> login(String employeeId, String password) async {
    await _simulateDelay();
    if (employeeId.trim() != demoEmployeeId || password != demoPassword) {
      throw Exception("401 Unauthorized: invalid credentials");
    }
    return "mock_token_${DateTime.now().millisecondsSinceEpoch}";
  }

  @override
  Future<void> deleteAccount(String employeeId) async {}

  @override
  Future<void> changePassword({required String employeeId, required String currentPassword, required String newPassword}) async {
    await _simulateDelay();
    if (currentPassword != demoPassword) {
      throw Exception("401 Unauthorized: wrong current password");
    }
  }

  @override
  Future<LeaveBalance> fetchLeaveBalance(String employeeId) async => const LeaveBalance(fieldBalance: 0, annualTotal: 30, annualUsed: 0);

  @override
  Future<EmployeeModel> fetchEmployeeProfile(String employeeId) async {
    await _simulateDelay();
    return EmployeeModel(
      employeeId: demoEmployeeId,
      nationalId: "119900000842",
      fullNameAr: "محمد أحمد",
      fullNameEn: "Mohamed Ahmed",
      jobTitle: "مشغّل أول",
      department: "عمليات",
      system: "shift",
      siteType: "field",
      maritalStatus: "marriedWithDependents",
      joinDate: DateTime(2020, 5, 15),
      basicSalary: 3515,
      areaAllowance: 0,
      annualLeaveDays: 14,
    );
  }

  @override
  Future<String> getPayrollVersion(String employeeId) async {
    await _simulateDelay(150);
    return "demo-v1";
  }

  @override
  Future<SalaryModel> fetchSalaryDetails(String employeeId, {required int month, required int year}) async {
    await _simulateDelay();
    return _buildSalaryModel(month, year);
  }

  @override
  Future<List<SalaryModel>> fetchSalaryHistory(String employeeId, {int limitMonths = 12}) async {
    await _simulateDelay();
    final now = DateTime.now();
    final List<SalaryModel> list = [];
    for (int i = 0; i < limitMonths; i++) {
      final date = DateTime(now.year, now.month - i, 1);
      final variance = (i % 4 == 0) ? 350 : (i % 3 == 0 ? -200 : 80);
      list.add(_buildSalaryModel(date.month, date.year, netOverride: 10502.000 + (variance * (i == 0 ? 0 : 1)) - (i * 45)));
    }
    return list;
  }

  SalaryModel _buildSalaryModel(int month, int year, {double? netOverride}) {
    return SalaryModel(
      employeeId: demoEmployeeId,
      payrollVersion: "demo-v1",
      month: month,
      year: year,
      basicSalary: 3515.000,
      areaAllowance: 1196.000,
      otherAllowances: 1288.000 + 366.000 + 1431.000 + 366.000,
      totalEarnings: 8162.000,
      totalDeductions: 793.667,
      netSalary: netOverride ?? 10502.000,
      earnings: [
        EarningItemModel(labelAr: "الراتب الأساسي", labelEn: "Basic Salary", amount: 3515.000),
        EarningItemModel(labelAr: "علاوة المنطقة", labelEn: "Area Allowance", amount: 1196.000),
        EarningItemModel(labelAr: "علاوة T (16 يوم)", labelEn: "T Allowance (16 Days)", amount: 1288.000),
        EarningItemModel(labelAr: "تغيير وردية (يومين)", labelEn: "Shift Change (2 Days)", amount: 366.000),
        EarningItemModel(labelAr: "إضافي 150% (23:50)", labelEn: "Overtime 150% (23:50h)", amount: 1431.000),
        EarningItemModel(labelAr: "إضافي 200% (9:00)", labelEn: "Overtime 200% (9:00h)", amount: 366.000),
      ],
      deductions: [
        DeductionItemModel(labelAr: "الضمان الاجتماعي", labelEn: "Social Security", percentage: 0.05125, amount: 474.844),
        DeductionItemModel(labelAr: "صندوق التضامن", labelEn: "Solidarity Fund", percentage: 0.01, amount: 92.960),
        DeductionItemModel(labelAr: "ضريبة الدخل", labelEn: "Income Tax", percentage: null, amount: 225.863),
      ],
    );
  }

  @override
  Future<List<CalendarDayModel>> fetchCalendar(String employeeId, {required int month, required int year}) async {
    await _simulateDelay();
    final daysInMonth = DateTime(year, month + 1, 0).day;
    final List<CalendarDayModel> days = [];
    for (int day = 1; day <= daysInMonth; day++) {
      final date = DateTime(year, month, day);
      CalendarDayType type;
      if (day <= 2) {
        type = CalendarDayType.shift;
      } else if (day <= 18) {
        type = CalendarDayType.tDay;
      } else if (day <= 20) {
        type = CalendarDayType.leave;
      } else if (day == 25) {
        type = CalendarDayType.holiday;
      } else {
        type = CalendarDayType.normal;
      }
      days.add(CalendarDayModel(gregorianDate: date, hijriDate: "", dayType: type));
    }
    return days;
  }

  @override
  Future<List<NotificationModel>> fetchNotifications(String employeeId) async {
    await _simulateDelay();
    final now = DateTime.now();
    return [
      NotificationModel(
        titleAr: "تحديث قسيمة راتب جديدة",
        titleEn: "New Payslip Update",
        bodyAr: "تم إصدار قسيمة راتب شهر ${now.month}/${now.year} الخاصة بك.",
        bodyEn: "Your payslip for this month has been issued.",
        category: "salary",
        createdAt: now.subtract(const Duration(hours: 2)),
      ),
      NotificationModel(
        titleAr: "تعديل في التقويم",
        titleEn: "Calendar Updated",
        bodyAr: "تم تحديث جدول الورديات الخاص بك لهذا الشهر.",
        bodyEn: "Your shift schedule has been updated.",
        category: "calendar",
        createdAt: now.subtract(const Duration(hours: 20)),
      ),
      NotificationModel(
        titleAr: "تعديل في التقويم",
        titleEn: "Calendar Updated",
        bodyAr: "تمت إضافة يوم إجازة جديد إلى رصيدك.",
        bodyEn: "A new leave day has been added to your balance.",
        category: "calendar",
        createdAt: now.subtract(const Duration(days: 3)),
      ),
    ];
  }

  @override
  Future<void> register(EmployeeModel profile, String password) async {}

  @override
  Future<void> updateProfile(EmployeeModel profile) async {}

  @override
  Future<AttendanceData?> fetchAttendance(String employeeId, {required int month, required int year}) async => null;

  @override
  Future<void> saveAttendance(String employeeId, {required int month, required int year, required AttendanceData data}) async {}
}
