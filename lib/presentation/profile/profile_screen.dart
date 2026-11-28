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
        title: const Text("الملف الشخصي"),
        actions: [IconButton(tooltip: "تعديل", icon: const Icon(Icons.edit_outlined), onPressed: () => context.push(AppRoutes.editProfile).then((_) => ref.invalidate(syncStateProvider)))],
      ),
      body: FutureBuilder<_ProfilePageData?>(
        future: _loadData(ref),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: AppColors.primaryBlue));
          }
          final data = snapshot.data;
          if (data == null) {
            return const Center(
              child: Padding(padding: EdgeInsets.all(24), child: Text("تعذّر تحميل بيانات الملف الشخصي.\nتأكد من الاتصال بالإنترنت لمزامنة بياناتك أول مرة.", textAlign: TextAlign.center, style: TextStyle(color: AppColors.textSecondary))),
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
                      const CircleAvatar(radius: 36, backgroundColor: AppColors.surfaceLight, child: Icon(Icons.person, size: 40, color: AppColors.textSecondary)),
                      const SizedBox(height: 12),
                      Text(AppLocale.pick(employee.fullNameAr, employee.fullNameEn), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                      Text(AppLocale.isEnglish ? employee.fullNameAr : employee.fullNameEn, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(color: AppColors.surfaceLight, borderRadius: BorderRadius.circular(20)),
                        child: Text("رقم الموظف : ${employee.employeeId}", style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _InfoSectionCard(
                titleAr: "معلومات الوظيفة",
                rows: [
                  _InfoRow(labelAr: "الرقم الوطني", labelEn: "National ID", value: _maskNationalId(employee.nationalId)),
                  _InfoRow(labelAr: "المسمى الوظيفي", labelEn: "Job Title", value: employee.jobTitle.isEmpty ? "—" : employee.jobTitle),
                  _InfoRow(labelAr: "القسم", labelEn: "Department", value: employee.department),
                  _InfoRow(labelAr: "نظام العمل", labelEn: "Work System", value: employee.system == "daily" ? "يومي (Daily)" : "وردية (Shift)"),
                  _InfoRow(labelAr: "موقع العمل", labelEn: "Work Site", value: employee.siteType == "port" ? "موانئ بحرية" : "حقول برية"),
                  _InfoRow(labelAr: "الحالة الاجتماعية", labelEn: "Marital Status", value: _marital(employee.maritalStatus)),
                  _InfoRow(labelAr: "تاريخ الانضمام", labelEn: "Join Date", value: _formatDate(employee.joinDate)),
                ],
              ),
              const SizedBox(height: 16),
              _InfoSectionCard(
                titleAr: "البيانات الأساسية",
                rows: [
                  _InfoRow(labelAr: "الراتب الأساسي", labelEn: "Basic Salary", value: "${employee.basicSalary.toStringAsFixed(3)} د.ل"),
                  _InfoRow(labelAr: "بدل الإنتاج", labelEn: "Production Allowance", value: "${employee.productivityBonus.toStringAsFixed(3)} د.ل"),
                  _InfoRow(labelAr: "بدل المنطقة اليومي", labelEn: "Daily Area Allowance", value: employee.areaAllowance > 0 ? "${employee.areaAllowance.toStringAsFixed(0)} د.ل" : "تلقائي"),
                  _InfoRow(labelAr: "علاوة التميز", labelEn: "Excellence Allowance", value: "${employee.excellenceAllowance.toStringAsFixed(3)} د.ل"),
                  _InfoRow(labelAr: "أيام الإجازة السنوية", labelEn: "Annual Leave Days", value: employee.annualLeaveDays.toStringAsFixed(0)),
                ],
              ),
              const SizedBox(height: 16),
              _InfoSectionCard(
                titleAr: "معلومات الراتب",
                rows: salary == null
                    ? [const _InfoRow(labelAr: "لا توجد بيانات لهذا الشهر بعد", labelEn: "", value: "")]
                    : [
                        _InfoRow(labelAr: "الراتب الأساسي", labelEn: "Basic Salary", value: "${salary.basicSalary.toStringAsFixed(3)} د.ل"),
                        _InfoRow(labelAr: "علاوة المنطقة", labelEn: "Area Allowance", value: "${salary.areaAllowance.toStringAsFixed(3)} د.ل"),
                        _InfoRow(labelAr: "العلاوات الأخرى", labelEn: "Other Allowances", value: "${salary.otherAllowances.toStringAsFixed(3)} د.ل"),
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
        return "متزوج لا يعول";
      case "marriedWithDependents":
        return "متزوج يعول";
      default:
        return "أعزب";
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
