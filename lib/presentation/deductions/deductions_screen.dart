import "../../core/i18n/app_locale.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "../../core/constants/app_colors.dart";
import "../../core/database/app_database.dart";
import "../providers/auth_provider.dart";
import "../providers/data_providers.dart";

class DeductionsScreen extends ConsumerWidget {
  const DeductionsScreen({super.key});

  Future<List<DeductionItem>?> _loadData(WidgetRef ref) async {
    final db = ref.read(appDatabaseProvider);
    final salaryRepo = ref.read(salaryRepositoryProvider);
    final employeeId = ref.read(authProvider).employeeId;
    if (employeeId == null) return null;
    final now = DateTime.now();
    final salary = await salaryRepo.getCachedSalary(employeeId, now.month, now.year);
    if (salary == null) return null;
    return db.getDeductionsForSalary(salary.id);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: Text("الاستقطاعات".t),
      ),
      body: FutureBuilder<List<DeductionItem>?>(
        future: _loadData(ref),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: AppColors.primaryBlue));
          }
          final items = snapshot.data;
          if (items == null || items.isEmpty) {
            return Center(
              child: Padding(padding: EdgeInsets.all(24), child: Text("لا توجد بيانات استقطاعات لهذا الشهر بعد.".t, textAlign: TextAlign.center, style: TextStyle(color: AppColors.textSecondary))),
            );
          }
          final total = items.fold<double>(0, (sum, d) => sum + d.amount);
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              ...items.map((d) => _DeductionRow(item: d)),
              const Divider(height: 32),
              _DeductionRow(item: null, overrideLabel: "إجمالي الاستقطاعات".t, overrideValue: total, bold: true),
              const SizedBox(height: 24),
              Card(
                color: AppColors.surfaceLight,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: const [
                      Icon(Icons.wifi_off, color: AppColors.textMuted, size: 20),
                      SizedBox(width: 10),
                      Expanded(child: Text("جميع الحسابات المعروضة هنا تتم محليًا على جهازك (أوفلاين) اعتمادًا على آخر بيانات وصلت من السيرفر.".t, style: TextStyle(fontSize: 12, color: AppColors.textSecondary))),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 40),
            ],
          );
        },
      ),
    );
  }
}

class _DeductionRow extends StatelessWidget {
  const _DeductionRow({this.item, this.overrideLabel, this.overrideValue, this.bold = false});
  final DeductionItem? item;
  final String? overrideLabel;
  final double? overrideValue;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final label = overrideLabel ?? (item!.percentage != null ? "${AppLocale.pick(item!.labelAr, item!.labelEn)} (${(item!.percentage! * 100).toStringAsFixed(3)}%)" : AppLocale.pick(item!.labelAr, item!.labelEn));
    final labelEn = item?.labelEn ?? "";
    final value = overrideValue ?? item!.amount;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(fontSize: 14, fontWeight: bold ? FontWeight.w800 : FontWeight.w500)),
                if (!AppLocale.isEnglish && labelEn.isNotEmpty) Text(labelEn, style: TextStyle(fontSize: 12.5, color: AppColors.textMuted)),
              ],
            ),
          ),
          Text("{0} د.ل".tf([value.toStringAsFixed(3)]), style: TextStyle(fontSize: 14, fontWeight: bold ? FontWeight.w800 : FontWeight.w600, color: AppColors.dangerRed)),
        ],
      ),
    );
  }
}
