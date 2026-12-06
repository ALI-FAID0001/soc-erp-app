import "dart:convert";
import "package:flutter/foundation.dart" show protected;
import "dart:isolate";
import "dart:math";
import "package:crypto/crypto.dart";

import "../../../core/security/secure_storage_service.dart";
import "../../../domain/attendance/attendance_calculator.dart";
import "../../../domain/attendance/attendance_data.dart";
import "../../models/calendar_notification_models.dart";
import "../../models/employee_model.dart";
import "../../models/leave_balance.dart";
import "../../models/salary_model.dart";
import "api_service.dart";
import "mock_api_service.dart";

/// خدمة تعمل على الهاتف نفسه بدون سيرفر:
/// - حسابات حقيقية تُنشأ بالتسجيل وتُحفظ مشفّرة في التخزين الآمن (كلمة المرور مجزّأة بملح).
/// - الراتب يُحسب من الملف الشخصي وأيام الحضور المحفوظة بحسب دليل المعدلات.
/// - حساب التجربة 1001 / 123456 يبقى بيانات تجريبية جاهزة.
class LocalApiService implements ApiService {
  LocalApiService() : _demo = MockApiService();

  final MockApiService _demo;
  static const _calc = AttendanceCalculator();

  static const bool _demoEnabled = bool.fromEnvironment("ENABLE_DEMO", defaultValue: false);
  @protected
  bool isDemo(String id) => _demoEnabled && id.trim() == MockApiService.demoEmployeeId;

  // ---------- التخزين ----------
  String _key(String id) => "acct_${id.trim()}";

  // نسخة في الذاكرة: قراءة التخزين الآمن (Keystore) بطيئة وتتكرر في كل شاشة.
  final Map<String, String> _rawCache = {};

  Future<Map<String, dynamic>?> loadAccount(String id) async {
    final k = _key(id);
    var raw = _rawCache[k];
    if (raw == null) {
      raw = await SecureStorageService.readValue(k);
      if (raw == null) return null;
      _rawCache[k] = raw;
    }
    return jsonDecode(raw) as Map<String, dynamic>;
  }

  Future<void> saveAccount(String id, Map<String, dynamic> acct) async {
    final raw = jsonEncode(acct);
    await SecureStorageService.writeValue(_key(id), raw);
    _rawCache[_key(id)] = raw;
  }

  static const int _pbkdf2Iterations = 60000;

  /// PBKDF2-HMAC-SHA256 (يُنفَّذ في Isolate حتى لا يجمّد الواجهة).
  static Future<String> _pbkdf2(String salt, String password, int iterations) {
    return Isolate.run(() {
      final hmac = Hmac(sha256, utf8.encode(password));
      final saltBytes = utf8.encode(salt);
      var u = hmac.convert([...saltBytes, 0, 0, 0, 1]).bytes;
      final out = List<int>.from(u);
      for (var i = 1; i < iterations; i++) {
        u = hmac.convert(u).bytes;
        for (var j = 0; j < out.length; j++) {
          out[j] ^= u[j];
        }
      }
      return base64UrlEncode(out);
    });
  }

  /// الطريقة القديمة (للحسابات المنشأة قبل الترقية فقط).
  static String _legacyHash(String salt, String password) {
    var digest = sha256.convert(utf8.encode("$salt:$password")).bytes;
    for (var i = 0; i < 5000; i++) {
      digest = sha256.convert([...digest, ...utf8.encode(salt)]).bytes;
    }
    return base64UrlEncode(digest);
  }

  static bool _constEq(String a, String b) {
    if (a.length != b.length) return false;
    var r = 0;
    for (var i = 0; i < a.length; i++) {
      r |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return r == 0;
  }

  /// يتحقق من كلمة المرور، ويرقّي الحساب القديم إلى PBKDF2 عند النجاح.
  Future<bool> _verify(String id, Map<String, dynamic> acct, String password) async {
    final salt = acct["salt"] as String;
    final stored = acct["hash"] as String;
    if (acct["alg"] == "pbkdf2") {
      return _constEq(await _pbkdf2(salt, password, (acct["iter"] as int?) ?? _pbkdf2Iterations), stored);
    }
    if (!_constEq(_legacyHash(salt, password), stored)) return false;
    acct["hash"] = await _pbkdf2(salt, password, _pbkdf2Iterations);
    acct["alg"] = "pbkdf2";
    acct["iter"] = _pbkdf2Iterations;
    await saveAccount(id, acct);
    return true;
  }

  // ---------- قفل المحاولات الخاطئة ----------
  String _lockKey(String id) => "lock_${id.trim()}";

  Future<void> _checkLock(String id) async {
    final raw = await SecureStorageService.readValue(_lockKey(id));
    if (raw == null) return;
    final until = (jsonDecode(raw) as Map<String, dynamic>)["until"] as int? ?? 0;
    if (DateTime.now().millisecondsSinceEpoch < until) throw Exception("429 locked");
  }

  Future<void> _recordFailure(String id) async {
    final raw = await SecureStorageService.readValue(_lockKey(id));
    var fails = raw == null ? 0 : ((jsonDecode(raw) as Map<String, dynamic>)["fails"] as int? ?? 0);
    fails++;
    var until = 0;
    if (fails >= 5) {
      final minutes = min(60, 1 << min(6, fails - 5)); // 1,2,4,8,... حتى ساعة
      until = DateTime.now().add(Duration(minutes: minutes)).millisecondsSinceEpoch;
    }
    await SecureStorageService.writeValue(_lockKey(id), jsonEncode({"fails": fails, "until": until}));
  }

  Future<void> _clearFailures(String id) => SecureStorageService.deleteValue(_lockKey(id));

  static String _newSalt() {
    final r = Random.secure();
    return base64UrlEncode(List<int>.generate(16, (_) => r.nextInt(256)));
  }

  Future<Map<String, dynamic>> _require(String id) async {
    final acct = await loadAccount(id);
    if (acct == null) throw Exception("404 account not found");
    return acct;
  }

  EmployeeModel _profileOf(Map<String, dynamic> acct) => EmployeeModel.fromJson(acct["profile"] as Map<String, dynamic>);

  // ---------- المصادقة ----------
  @override
  Future<String> login(String employeeId, String password) async {
    if (isDemo(employeeId)) return _demo.login(employeeId, password);
    final acct = await loadAccount(employeeId);
    if (acct == null) throw Exception("401 Unauthorized: unknown account");
    await _checkLock(employeeId);
    final ok = await _verify(employeeId.trim(), acct, password);
    if (!ok) {
      await _recordFailure(employeeId);
      throw Exception("401 Unauthorized: invalid credentials");
    }
    await _clearFailures(employeeId);
    return "local_${DateTime.now().millisecondsSinceEpoch}";
  }

  @override
  Future<void> register(EmployeeModel profile, String password) async {
    final id = profile.employeeId.trim();
    if (isDemo(id) || await loadAccount(id) != null) throw Exception("409 account exists");
    final salt = _newSalt();
    await saveAccount(id, {
      "salt": salt,
      "alg": "pbkdf2",
      "iter": _pbkdf2Iterations,
      "hash": await _pbkdf2(salt, password, _pbkdf2Iterations),
      "profile": profile.toJson(),
      "version": DateTime.now().millisecondsSinceEpoch,
      "months": <String, dynamic>{},
    });
  }

  @override
  Future<void> deleteAccount(String employeeId) async {
    if (isDemo(employeeId)) return;
    _rawCache.remove(_key(employeeId));
    await SecureStorageService.deleteValue(_key(employeeId));
    await SecureStorageService.deleteValue(_lockKey(employeeId));
  }

  @override
  Future<void> changePassword({required String employeeId, required String currentPassword, required String newPassword}) async {
    if (isDemo(employeeId)) return _demo.changePassword(employeeId: employeeId, currentPassword: currentPassword, newPassword: newPassword);
    final acct = await _require(employeeId);
    await _checkLock(employeeId);
    if (!await _verify(employeeId.trim(), acct, currentPassword)) {
      await _recordFailure(employeeId);
      throw Exception("401 Unauthorized: wrong current password");
    }
    await _clearFailures(employeeId);
    final salt = _newSalt();
    acct["salt"] = salt;
    acct["alg"] = "pbkdf2";
    acct["iter"] = _pbkdf2Iterations;
    acct["hash"] = await _pbkdf2(salt, newPassword, _pbkdf2Iterations);
    await saveAccount(employeeId, acct);
  }

  // ---------- الملف الشخصي ----------
  @override
  Future<EmployeeModel> fetchEmployeeProfile(String employeeId) async {
    if (isDemo(employeeId)) return _demo.fetchEmployeeProfile(employeeId);
    return _profileOf(await _require(employeeId));
  }

  @override
  Future<void> updateProfile(EmployeeModel profile) async {
    if (isDemo(profile.employeeId)) return;
    final acct = await _require(profile.employeeId);
    acct["profile"] = profile.toJson();
    acct["version"] = DateTime.now().millisecondsSinceEpoch;
    await saveAccount(profile.employeeId, acct);
  }

  // ---------- الحضور ----------
  String _monthKey(int month, int year) => "$year-${month.toString().padLeft(2, "0")}";

  @override
  Future<AttendanceData?> fetchAttendance(String employeeId, {required int month, required int year}) async {
    if (isDemo(employeeId)) return null;
    final acct = await _require(employeeId);
    final raw = (acct["months"] as Map<String, dynamic>)[_monthKey(month, year)];
    if (raw == null) return null;
    return AttendanceData.fromJson(raw as Map<String, dynamic>);
  }

  @override
  Future<void> saveAttendance(String employeeId, {required int month, required int year, required AttendanceData data}) async {
    if (isDemo(employeeId)) return;
    final acct = await _require(employeeId);
    (acct["months"] as Map<String, dynamic>)[_monthKey(month, year)] = data.toJson();
    acct["version"] = DateTime.now().millisecondsSinceEpoch;
    await saveAccount(employeeId, acct);
  }

  @override
  Future<LeaveBalance> fetchLeaveBalance(String employeeId) async {
    if (isDemo(employeeId)) return _demo.fetchLeaveBalance(employeeId);
    final acct = await _require(employeeId);
    final p = _profileOf(acct);
    final year = DateTime.now().year;
    var field = 0;
    var annualUsed = 0;
    (acct["months"] as Map<String, dynamic>).forEach((key, raw) {
      final parts = key.split("-");
      final y = int.tryParse(parts[0]);
      final m = parts.length > 1 ? int.tryParse(parts[1]) : null;
      if (y == null || m == null) return;
      final data = AttendanceData.fromJson(raw as Map<String, dynamic>);
      if (data.entries.values.every((e) => e.code == DayCode.none)) return; // شهر بلا إدخال
      final s = _calc.calculate(_inputFor(p, m, y, data)).summary;
      field += s.fieldLeaveChange;
      if (y == year) annualUsed += s.annualLeaveUsed;
    });
    return LeaveBalance(fieldBalance: field, annualTotal: p.annualLeaveDays, annualUsed: annualUsed);
  }

  // ---------- الراتب ----------
  @override
  Future<String> getPayrollVersion(String employeeId) async {
    if (isDemo(employeeId)) return _demo.getPayrollVersion(employeeId);
    final acct = await _require(employeeId);
    return "local-${acct["version"]}";
  }

  static double _yearsOfService(DateTime join, DateTime at) => at.difference(join).inDays / 365.25;

  AttendanceInput _inputFor(EmployeeModel p, int month, int year, AttendanceData data) {
    return AttendanceInput(
      year: year,
      month: month,
      site: p.siteType == "port" ? SiteType.port : SiteType.field,
      entries: data.entries,
      holidays: data.holidays,
      ramadanDays: data.ramadanDays,
      enable150: data.enable150,
      enable200: data.enable200,
      defaultExtraHours: p.isDaily ? 2 : 0,
      basicSalary: p.basicSalary,
      productivityBonus: p.productivityBonus,
      excellenceAllowance: p.excellenceAllowance,
      yearsOfService: _yearsOfService(p.joinDate, DateTime(year, month, 28)),
      marital: _marital(p.maritalStatus),
      dailyAreaOverride: p.areaAllowance,
    );
  }

  SalaryModel _compute(EmployeeModel p, String version, int month, int year, AttendanceData data) {
    final input = _inputFor(p, month, year, data);
    final r = _calc.calculate(input);
    final pay = r.pay;
    final s = r.summary;

    final earnings = <EarningItemModel>[
      EarningItemModel(labelAr: "الراتب الأساسي", labelEn: "Basic Salary", amount: p.basicSalary),
      if (p.productivityBonus > 0) EarningItemModel(labelAr: "الحافز الإنتاجي", labelEn: "Productivity Bonus", amount: p.productivityBonus),
      if (p.excellenceAllowance > 0) EarningItemModel(labelAr: "علاوة التميز", labelEn: "Excellence Allowance", amount: p.excellenceAllowance),
      EarningItemModel(labelAr: "علاوة المنطقة (${s.totalDays} يوم)", labelEn: "Area Allowance (${s.totalDays} days)", amount: pay.areaTotal),
      if (pay.value150 > 0) EarningItemModel(labelAr: "ساعات 150% (${pay.hours150Total.toStringAsFixed(0)} ساعة)", labelEn: "150% hours (${pay.hours150Total.toStringAsFixed(0)} h)", amount: pay.value150),
      if (pay.value200 > 0) EarningItemModel(labelAr: "ساعات 200% (${s.hours200} ساعة)", labelEn: "200% hours (${s.hours200} h)", amount: pay.value200),
    ];
    final tax = pay.tax1 + pay.tax2;
    final deductions = <DeductionItemModel>[
      DeductionItemModel(labelAr: "التأمينات الاجتماعية", labelEn: "Social Security", percentage: AttendanceCalculator.ssRate, amount: pay.socialSecurity),
      DeductionItemModel(labelAr: "التضامن الاجتماعي", labelEn: "Solidarity Fund", percentage: AttendanceCalculator.solidarityRate, amount: pay.solidarity),
      if (tax > 0) DeductionItemModel(labelAr: "ضريبة الدخل", labelEn: "Income Tax", percentage: null, amount: tax),
    ];
    final totalDeductions = pay.socialSecurity + pay.solidarity + tax;
    return SalaryModel(
      employeeId: p.employeeId,
      payrollVersion: version,
      month: month,
      year: year,
      basicSalary: p.basicSalary,
      areaAllowance: pay.areaTotal,
      otherAllowances: pay.totalAdditions - p.basicSalary - pay.areaTotal,
      totalEarnings: pay.totalAdditions,
      totalDeductions: totalDeductions,
      netSalary: pay.net,
      earnings: earnings,
      deductions: deductions,
    );
  }

  static MaritalStatus _marital(String v) => MaritalStatus.values.firstWhere((m) => m.name == v, orElse: () => MaritalStatus.single);

  @override
  Future<SalaryModel> fetchSalaryDetails(String employeeId, {required int month, required int year}) async {
    if (isDemo(employeeId)) return _demo.fetchSalaryDetails(employeeId, month: month, year: year);
    final acct = await _require(employeeId);
    final raw = (acct["months"] as Map<String, dynamic>)[_monthKey(month, year)];
    final data = raw == null ? AttendanceData() : AttendanceData.fromJson(raw as Map<String, dynamic>);
    return _compute(_profileOf(acct), "local-${acct["version"]}", month, year, data);
  }

  @override
  Future<List<SalaryModel>> fetchSalaryHistory(String employeeId, {int limitMonths = 12}) async {
    if (isDemo(employeeId)) return _demo.fetchSalaryHistory(employeeId, limitMonths: limitMonths);
    final acct = await _require(employeeId);
    final profile = _profileOf(acct);
    final months = acct["months"] as Map<String, dynamic>;
    final now = DateTime.now();
    final result = <SalaryModel>[];
    for (var i = 0; i < limitMonths; i++) {
      final d = DateTime(now.year, now.month - i, 1);
      final raw = months[_monthKey(d.month, d.year)];
      // الأشهر التي لم تُدخل فيها أيام لا تظهر في السجل، عدا الشهر الحالي.
      if (raw == null && i != 0) continue;
      final data = raw == null ? AttendanceData() : AttendanceData.fromJson(raw as Map<String, dynamic>);
      result.add(_compute(profile, "local-${acct["version"]}", d.month, d.year, data));
    }
    return result;
  }

  // ---------- التقويم والإشعارات ----------
  @override
  Future<List<CalendarDayModel>> fetchCalendar(String employeeId, {required int month, required int year}) async {
    if (isDemo(employeeId)) return _demo.fetchCalendar(employeeId, month: month, year: year);
    final data = await fetchAttendance(employeeId, month: month, year: year) ?? AttendanceData();
    final n = DateTime(year, month + 1, 0).day;
    return [
      for (var d = 1; d <= n; d++)
        CalendarDayModel(gregorianDate: DateTime(year, month, d), hijriDate: "", dayType: _dayType(data, d)),
    ];
  }

  CalendarDayType _dayType(AttendanceData data, int day) {
    final code = data.entries[day]?.code ?? DayCode.none;
    switch (code) {
      case DayCode.d:
      case DayCode.n:
      case DayCode.w:
      case DayCode.dnSwap:
      case DayCode.tStar:
        return CalendarDayType.shift;
      case DayCode.t:
        return CalendarDayType.tDay;
      case DayCode.c:
      case DayCode.v:
        return CalendarDayType.leave;
      case DayCode.none:
        return data.holidays.contains(day) ? CalendarDayType.holiday : CalendarDayType.normal;
    }
  }

  @override
  Future<List<NotificationModel>> fetchNotifications(String employeeId) async {
    if (isDemo(employeeId)) return _demo.fetchNotifications(employeeId);
    final now = DateTime.now();
    return [
      NotificationModel(
        titleAr: "مرحباً بك في ميزان",
        titleEn: "Welcome to Mizan",
        bodyAr: "تم إنشاء حسابك. أدخل أيام حضورك من شاشة الحضور والغياب ليُحسب راتبك.",
        bodyEn: "Your account is ready. Enter your attendance days to calculate your salary.",
        category: "general",
        createdAt: now,
      ),
    ];
  }
}
