import "package:drift/drift.dart";

@DataClassName("Employee")
class Employees extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get employeeId => text()();
  TextColumn get nationalId => text().withDefault(const Constant(""))();
  TextColumn get fullNameAr => text()();
  TextColumn get fullNameEn => text()();
  TextColumn get department => text()();
  TextColumn get system => text()();
  DateTimeColumn get joinDate => dateTime()();
  TextColumn get photoUrl => text().nullable()();
  DateTimeColumn get lastSyncedAt => dateTime()();
  TextColumn get jobTitle => text().withDefault(const Constant(""))();
  TextColumn get siteType => text().withDefault(const Constant("field"))();
  TextColumn get maritalStatus => text().withDefault(const Constant("single"))();
  RealColumn get basicSalary => real().withDefault(const Constant(0))();
  RealColumn get productivityBonus => real().withDefault(const Constant(0))();
  RealColumn get areaAllowance => real().withDefault(const Constant(0))();
  RealColumn get excellenceAllowance => real().withDefault(const Constant(0))();
  RealColumn get annualLeaveDays => real().withDefault(const Constant(0))();

  @override
  List<Set<Column>> get uniqueKeys => [
        {employeeId},
      ];
}

@TableIndex(name: "idx_salary_employee_period", columns: {#employeeId, #year, #month})
@DataClassName("SalaryRecord")
class SalaryRecords extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get employeeId => text()();
  TextColumn get payrollVersion => text()();
  IntColumn get month => integer()();
  IntColumn get year => integer()();
  RealColumn get basicSalary => real()();
  RealColumn get areaAllowance => real()();
  RealColumn get otherAllowances => real()();
  RealColumn get totalEarnings => real()();
  RealColumn get totalDeductions => real()();
  RealColumn get netSalary => real()();
  DateTimeColumn get fetchedAt => dateTime()();

  @override
  List<Set<Column>> get uniqueKeys => [
        {employeeId, month, year},
      ];
}

@TableIndex(name: "idx_earning_salary", columns: {#salaryRecordId})
@DataClassName("EarningItem")
class EarningItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get salaryRecordId => integer().references(SalaryRecords, #id)();
  TextColumn get labelAr => text()();
  TextColumn get labelEn => text()();
  RealColumn get amount => real()();
}

@TableIndex(name: "idx_deduction_salary", columns: {#salaryRecordId})
@DataClassName("DeductionItem")
class DeductionItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get salaryRecordId => integer().references(SalaryRecords, #id)();
  TextColumn get labelAr => text()();
  TextColumn get labelEn => text()();
  RealColumn get percentage => real().nullable()();
  RealColumn get amount => real()();
}

@DataClassName("CalendarDay")
class CalendarDays extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get employeeId => text()();
  DateTimeColumn get gregorianDate => dateTime()();
  TextColumn get hijriDate => text()();
  TextColumn get dayType => text()();

  @override
  List<Set<Column>> get uniqueKeys => [
        {employeeId, gregorianDate},
      ];
}

@TableIndex(name: "idx_notification_created", columns: {#createdAt})
@DataClassName("NotificationItem")
class NotificationItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get titleAr => text()();
  TextColumn get titleEn => text()();
  TextColumn get bodyAr => text()();
  TextColumn get bodyEn => text()();
  TextColumn get category => text()();
  DateTimeColumn get createdAt => dateTime()();
  BoolColumn get isRead => boolean().withDefault(const Constant(false))();
}

@DataClassName("SyncStatusData")
class SyncStatus extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get lastPayrollVersion => text().nullable()();
  DateTimeColumn get lastSyncTime => dateTime().nullable()();
  BoolColumn get isSyncing => boolean().withDefault(const Constant(false))();
}
