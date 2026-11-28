import "dart:io";
import "package:drift/drift.dart";
import "package:drift/native.dart";
import "package:path_provider/path_provider.dart";
import "package:path/path.dart" as p;
import "package:sqlcipher_flutter_libs/sqlcipher_flutter_libs.dart";
import "package:sqlite3/open.dart";
import "package:flutter/foundation.dart" show debugPrint;
import "tables.dart";
import "../security/secure_storage_service.dart";

part "app_database.g.dart";

@DriftDatabase(
  tables: [Employees, SalaryRecords, EarningItems, DeductionItems, CalendarDays, NotificationItems, SyncStatus],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openEncryptedConnection());

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) async {
          await m.createAll();
        },
        onUpgrade: (Migrator m, int from, int to) async {
          if (from < 2) {
            await m.addColumn(employees, employees.jobTitle);
            await m.addColumn(employees, employees.siteType);
            await m.addColumn(employees, employees.maritalStatus);
            await m.addColumn(employees, employees.basicSalary);
            await m.addColumn(employees, employees.productivityBonus);
            await m.addColumn(employees, employees.areaAllowance);
            await m.addColumn(employees, employees.excellenceAllowance);
            await m.addColumn(employees, employees.annualLeaveDays);
            await customStatement("CREATE INDEX IF NOT EXISTS idx_salary_employee_period ON salary_records (employee_id, year, month)");
            await customStatement("CREATE INDEX IF NOT EXISTS idx_earning_salary ON earning_items (salary_record_id)");
            await customStatement("CREATE INDEX IF NOT EXISTS idx_deduction_salary ON deduction_items (salary_record_id)");
            await customStatement("CREATE INDEX IF NOT EXISTS idx_notification_created ON notification_items (created_at)");
          }
        },
      );

  Future<SalaryRecord?> getSalaryForMonth(String employeeId, int month, int year) {
    return (select(salaryRecords)
          ..where((t) => t.employeeId.equals(employeeId) & t.month.equals(month) & t.year.equals(year)))
        .getSingleOrNull();
  }

  Future<List<SalaryRecord>> getSalaryHistory(String employeeId, {int limitMonths = 12}) {
    return (select(salaryRecords)
          ..where((t) => t.employeeId.equals(employeeId))
          ..orderBy([(t) => OrderingTerm.desc(t.year), (t) => OrderingTerm.desc(t.month)])
          ..limit(limitMonths))
        .get();
  }

  Future<List<EarningItem>> getEarningsForSalary(int salaryRecordId) {
    return (select(earningItems)..where((t) => t.salaryRecordId.equals(salaryRecordId))).get();
  }

  Future<List<DeductionItem>> getDeductionsForSalary(int salaryRecordId) {
    return (select(deductionItems)..where((t) => t.salaryRecordId.equals(salaryRecordId))).get();
  }

  Future<Employee?> getEmployee(String employeeId) {
    return (select(employees)..where((t) => t.employeeId.equals(employeeId))).getSingleOrNull();
  }

  Future<List<CalendarDay>> getCalendarForMonth(String employeeId, int month, int year) {
    final start = DateTime(year, month, 1);
    final end = DateTime(year, month + 1, 1);
    return (select(calendarDays)
          ..where((t) =>
              t.employeeId.equals(employeeId) &
              t.gregorianDate.isBiggerOrEqualValue(start) &
              t.gregorianDate.isSmallerThanValue(end)))
        .get();
  }

  Stream<List<NotificationItem>> watchNotifications() {
    return (select(notificationItems)..orderBy([(t) => OrderingTerm.desc(t.createdAt)])).watch();
  }

  Future<int> unreadNotificationCount() async {
    final items = await (select(notificationItems)..where((t) => t.isRead.equals(false))).get();
    return items.length;
  }

  Future<SyncStatusData?> getSyncStatus() {
    return select(syncStatus).getSingleOrNull();
  }

  Future<void> updateSyncStatus(String payrollVersion) async {
    final existing = await getSyncStatus();
    if (existing == null) {
      await into(syncStatus).insert(SyncStatusCompanion.insert(
        lastPayrollVersion: Value(payrollVersion),
        lastSyncTime: Value(DateTime.now()),
      ));
    } else {
      await (update(syncStatus)..where((t) => t.id.equals(existing.id))).write(SyncStatusCompanion(
        lastPayrollVersion: Value(payrollVersion),
        lastSyncTime: Value(DateTime.now()),
      ));
    }
  }

  Future<void> clearAllData() async {
    await delete(employees).go();
    await delete(salaryRecords).go();
    await delete(earningItems).go();
    await delete(deductionItems).go();
    await delete(calendarDays).go();
    await delete(notificationItems).go();
    await delete(syncStatus).go();
  }
}

LazyDatabase _openEncryptedConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, "soc_erp.db"));

    final encryptionKey = await SecureStorageService.getOrCreateDatabaseKey();

    return NativeDatabase.createInBackground(
      file,
      isolateSetup: () async {
        open.overrideFor(OperatingSystem.android, openCipherOnAndroid);
      },
      setup: (rawDb) {
        final cipherVersion = rawDb.select("PRAGMA cipher_version;");
        if (cipherVersion.isEmpty) {
          debugPrint("WARNING: SQLCipher is not active, the database is NOT encrypted");
        }
        rawDb.execute("PRAGMA key = '$encryptionKey';");
        rawDb.execute("PRAGMA cipher_page_size = 4096;");
        rawDb.execute("PRAGMA kdf_iter = 64000;");
      },
    );
  });
}
