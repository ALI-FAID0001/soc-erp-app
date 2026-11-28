import "package:drift/drift.dart" show Value, DoUpdate;
import "../../core/database/app_database.dart";
import "../../core/database/tables.dart";
import "../datasources/remote/api_service.dart";
import "../models/salary_model.dart";

class SalaryRepository {
  SalaryRepository(this._db, this._api);
  final AppDatabase _db;
  final ApiService _api;

  Future<SalaryRecord?> getCachedSalary(String employeeId, int month, int year) {
    return _db.getSalaryForMonth(employeeId, month, year);
  }

  Future<List<SalaryRecord>> getCachedSalaryHistory(String employeeId, {int limitMonths = 12}) {
    return _db.getSalaryHistory(employeeId, limitMonths: limitMonths);
  }

  Future<void> fetchAndCacheSalary(String employeeId, {required int month, required int year}) async {
    final remote = await _api.fetchSalaryDetails(employeeId, month: month, year: year);
    await _saveSalaryModel(remote);
  }

  Future<void> fetchAndCacheHistory(String employeeId, {int limitMonths = 12}) async {
    final list = await _api.fetchSalaryHistory(employeeId, limitMonths: limitMonths);
    for (final model in list) {
      await _saveSalaryModel(model);
    }
  }

  Future<void> _saveSalaryModel(SalaryModel model) async {
    final companion = SalaryRecordsCompanion(
      employeeId: Value(model.employeeId),
      payrollVersion: Value(model.payrollVersion),
      month: Value(model.month),
      year: Value(model.year),
      basicSalary: Value(model.basicSalary),
      areaAllowance: Value(model.areaAllowance),
      otherAllowances: Value(model.otherAllowances),
      totalEarnings: Value(model.totalEarnings),
      totalDeductions: Value(model.totalDeductions),
      netSalary: Value(model.netSalary),
      fetchedAt: Value(DateTime.now()),
    );

    await _db.into(_db.salaryRecords).insert(
          companion,
          onConflict: DoUpdate(
            (old) => companion,
            target: [_db.salaryRecords.employeeId, _db.salaryRecords.month, _db.salaryRecords.year],
          ),
        );

    final saved = await _db.getSalaryForMonth(model.employeeId, model.month, model.year);
    if (saved == null) return;
    final salaryRecordId = saved.id;

    await (_db.delete(_db.earningItems)..where((t) => t.salaryRecordId.equals(salaryRecordId))).go();
    await (_db.delete(_db.deductionItems)..where((t) => t.salaryRecordId.equals(salaryRecordId))).go();

    for (final earning in model.earnings) {
      await _db.into(_db.earningItems).insert(EarningItemsCompanion.insert(
            salaryRecordId: salaryRecordId,
            labelAr: earning.labelAr,
            labelEn: earning.labelEn,
            amount: earning.amount,
          ));
    }

    for (final deduction in model.deductions) {
      await _db.into(_db.deductionItems).insert(DeductionItemsCompanion.insert(
            salaryRecordId: salaryRecordId,
            labelAr: deduction.labelAr,
            labelEn: deduction.labelEn,
            percentage: Value(deduction.percentage),
            amount: deduction.amount,
          ));
    }
  }

  Future<String> getRemotePayrollVersion(String employeeId) {
    return _api.getPayrollVersion(employeeId);
  }
}
