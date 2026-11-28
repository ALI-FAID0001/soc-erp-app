import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "../../core/constants/app_colors.dart";
import "package:go_router/go_router.dart";
import "../../core/database/app_database.dart";
import "../../core/i18n/app_locale.dart";
import "../../core/router/app_router.dart";
import "../providers/auth_provider.dart";
import "../providers/data_providers.dart";

class _ProfilePageData {
  final Employee employee;
  final SalaryRecord? currentSalary;
  _ProfilePageData({required this.employee, this.currentSalary});
}

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  Future<_ProfilePageData?> _loadData(WidgetRef ref) async {
    final db = ref.read(appDatabaseProvider);
    final employeeId = ref.read(authProvider).employeeId;
    if (employeeId == null) return null;
    final employee = await db.getEmployee(employeeId);
    if (employee == null) return null;
    final now = DateTime.now();
    final salary = await db.getSalaryForMonth(employeeId, now.month, now.year);
    return _ProfilePageData(employee: employee, currentSalary: salary);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: Text("الملف الشخصي".t),
        actions: [IconButton(tooltip: "تعديل".t, icon: const Icon(Icons.edit_outlined), onPressed: () => context.push(AppRoutes.editProfile).then((_) => ref.invalidate(syncStateProvider)))],
      ),
      body: FutureBuilder<_ProfilePageData?>(
        future: _loadData(ref),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: AppColors.primaryBlue));
          }
          final data = snapshot.data;
          if (data == null) {
            return Center(
              child: Padding(padding: EdgeInsets.all(24), child: Text("تعذّر تحميل بيانات الملف الشخصي.\nتأكد من الاتصال بالإنترنت لمزامنة بياناتك أول مرة.".t, textAlign: TextAlign.center, style: TextStyle(color: AppColors.textSecondary))),
            );
          }
          final employee = data.employee;
          final salary = data.currentSalary;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      CircleAvatar(radius: 36, backgroundColor: AppColors.surfaceLight, child: Icon(Icons.person, size: 40, color: AppColors.textSecondary)),
                      const SizedBox(height: 12),
                      Text(AppLocale.pick(employee.fullNameAr, employee.fullNameEn), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                      Text(AppLocale.isEnglish ? employee.fullNameAr : employee.fullNameEn, style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(color: AppColors.surfaceLight, borderRadius: BorderRadius.circular(20)),
                        child: Text("رقم الموظف : {0}".tf([employee.employeeId]), style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _InfoSectionCard(
                titleAr: "معلومات الوظيفة".t,
                rows: [
                  _InfoRow(labelAr: "الرقم الوطني".t, labelEn: "National ID", value: _maskNationalId(employee.nationalId)),
                  _InfoRow(labelAr: "المسمى الوظيفي".t, labelEn: "Job Title", value: employee.jobTitle.isEmpty ? "—" : employee.jobTitle),
                  _InfoRow(labelAr: "القسم".t, labelEn: "Department", value: employee.department),
                  _InfoRow(labelAr: "نظام العمل".t, labelEn: "Work System", value: employee.system == "daily" ? "يومي (Daily)".t : "وردية (Shift)".t),
                  _InfoRow(labelAr: "موقع العمل".t, labelEn: "Work Site", value: employee.siteType == "port" ? "موانئ بحرية".t : "حقول برية".t),
                  _InfoRow(labelAr: "الحالة الاجتماعية".t, labelEn: "Marital Status", value: _marital(employee.maritalStatus)),
                  _InfoRow(labelAr: "تاريخ الانضمام".t, labelEn: "Join Date", value: _formatDate(employee.joinDate)),
                ],
              ),
              const SizedBox(height: 16),
              _InfoSectionCard(
                titleAr: "البيانات الأساسية".t,
                rows: [
                  _InfoRow(labelAr: "الراتب الأساسي".t, labelEn: "Basic Salary", value: "{0} د.ل".tf([employee.basicSalary.toStringAsFixed(3)])),
                  _InfoRow(labelAr: "بدل الإنتاج".t, labelEn: "Production Allowance", value: "{0} د.ل".tf([employee.productivityBonus.toStringAsFixed(3)])),
                  _InfoRow(labelAr: "بدل المنطقة اليومي".t, labelEn: "Daily Area Allowance", value: employee.areaAllowance > 0 ? "{0} د.ل".tf([employee.areaAllowance.toStringAsFixed(0)]) : "تلقائي"),
                  _InfoRow(labelAr: "علاوة التميز".t, labelEn: "Excellence Allowance", value: "{0} د.ل".tf([employee.excellenceAllowance.toStringAsFixed(3)])),
                  _InfoRow(labelAr: "أيام الإجازة السنوية".t, labelEn: "Annual Leave Days", value: employee.annualLeaveDays.toStringAsFixed(0)),
                ],
              ),
              const SizedBox(height: 16),
              _InfoSectionCard(
                titleAr: "معلومات الراتب".t,
                rows: salary == null
                    ? [_InfoRow(labelAr: "لا توجد بيانات لهذا الشهر بعد".t, labelEn: "", value: "")]
                    : [
                        _InfoRow(labelAr: "الراتب الأساسي".t, labelEn: "Basic Salary", value: "{0} د.ل".tf([salary.basicSalary.toStringAsFixed(3)])),
                        _InfoRow(labelAr: "علاوة المنطقة".t, labelEn: "Area Allowance", value: "{0} د.ل".tf([salary.areaAllowance.toStringAsFixed(3)])),
                        _InfoRow(labelAr: "العلاوات الأخرى".t, labelEn: "Other Allowances", value: "{0} د.ل".tf([salary.otherAllowances.toStringAsFixed(3)])),
                      ],
              ),
              const SizedBox(height: 80),
            ],
          );
        },
      ),
    );
  }

  String _marital(String v) {
    switch (v) {
      case "marriedNoDependents":
        return "متزوج لا يعول".t;
      case "marriedWithDependents":
        return "متزوج يعول".t;
      default:
        return "أعزب".t;
    }
  }

  String _maskNationalId(String id) {
    if (id.isEmpty) return "—";
    if (id.length <= 6) return id;
    return "${id.substring(0, 3)}${"•" * (id.length - 6)}${id.substring(id.length - 3)}";
  }

  String _formatDate(DateTime date) => "${date.year}-${date.month.toString().padLeft(2, "0")}-${date.day.toString().padLeft(2, "0")}";
}

class _InfoSectionCard extends StatelessWidget {
  const _InfoSectionCard({required this.titleAr, required this.rows});
  final String titleAr;
  final List<_InfoRow> rows;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(titleAr, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)), const SizedBox(height: 8), ...rows]),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.labelAr, required this.labelEn, required this.value});
  final String labelAr;
  final String labelEn;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(labelAr, style: const TextStyle(fontSize: 13)),
          Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
