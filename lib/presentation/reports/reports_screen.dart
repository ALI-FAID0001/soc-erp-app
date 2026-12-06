import "../../core/i18n/app_locale.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:fl_chart/fl_chart.dart";

import "../../core/constants/app_colors.dart";
import "../../core/database/app_database.dart";
import "../providers/auth_provider.dart";
import "../providers/data_providers.dart";
import "../widgets/bottom_nav_bar.dart";

class _ReportsData {
  final List<SalaryRecord> history;
  final List<DeductionItem> currentDeductions;
  _ReportsData({required this.history, required this.currentDeductions});
}

class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  Future<_ReportsData?> _loadData(WidgetRef ref) async {
    final db = ref.read(appDatabaseProvider);
    final salaryRepo = ref.read(salaryRepositoryProvider);
    final employeeId = ref.read(authProvider).employeeId;
    if (employeeId == null) return null;

    final history = await salaryRepo.getCachedSalaryHistory(employeeId, limitMonths: 12);
    if (history.isEmpty) return _ReportsData(history: [], currentDeductions: []);

    final sorted = history.reversed.toList();
    final latest = history.first;
    final deductions = await db.getDeductionsForSalary(latest.id);
    return _ReportsData(history: sorted, currentDeductions: deductions);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: Text("التقارير".t),
      ),
      body: FutureBuilder<_ReportsData?>(
        future: _loadData(ref),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: AppColors.primaryBlue));
          }
          final data = snapshot.data;
          if (data == null || data.history.isEmpty) {
            return Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text("لا توجد بيانات كافية بعد لعرض التقارير.\nستظهر التقارير تلقائيًا بعد مزامنة راتب شهر واحد على الأقل.".t, textAlign: TextAlign.center, style: TextStyle(color: AppColors.textSecondary)),
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _SectionTitle(titleAr: "اتجاه الراتب الصافي".t, titleEn: "Net Salary Trend"),
              const SizedBox(height: 12),
              _SalaryTrendChart(history: data.history),
              const SizedBox(height: 24),
              _SectionTitle(titleAr: "توزيع الاستقطاعات (آخر شهر)".t, titleEn: "Deductions Breakdown"),
              const SizedBox(height: 12),
              _DeductionsPieChart(deductions: data.currentDeductions),
              const SizedBox(height: 24),
              _SectionTitle(titleAr: "ملخص سنوي".t, titleEn: "Yearly Summary"),
              const SizedBox(height: 12),
              _YearlySummaryCard(history: data.history),
              const SizedBox(height: 80),
            ],
          );
        },
      ),
      bottomNavigationBar: const AppBottomNavBar(currentIndex: 3),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.titleAr, required this.titleEn});
  final String titleAr;
  final String titleEn;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(titleAr, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
        const SizedBox(width: 6),
        if (!AppLocale.isEnglish) Text("/ $titleEn", style: TextStyle(fontSize: 12.5, color: AppColors.textMuted)),
      ],
    );
  }
}

class _SalaryTrendChart extends StatelessWidget {
  const _SalaryTrendChart({required this.history});
  final List<SalaryRecord> history;

  @override
  Widget build(BuildContext context) {
    final spots = <FlSpot>[for (int i = 0; i < history.length; i++) FlSpot(i.toDouble(), history[i].netSalary)];
    final maxY = history.map((e) => e.netSalary).reduce((a, b) => a > b ? a : b);
    final minY = history.map((e) => e.netSalary).reduce((a, b) => a < b ? a : b);
    final padding = (maxY - minY).abs() * 0.2 + 100;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 16, 16, 8),
        child: SizedBox(
          height: 200,
          child: LineChart(
            LineChartData(
              minY: (minY - padding).clamp(0, double.infinity),
              maxY: maxY + padding,
              gridData: const FlGridData(drawVerticalLine: false),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 44,
                    getTitlesWidget: (value, meta) => Text(value >= 1000 ? "${(value / 1000).toStringAsFixed(1)}k" : value.toStringAsFixed(0), style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget: (value, meta) {
                      final i = value.toInt();
                      if (i < 0 || i >= history.length) return const SizedBox.shrink();
                      return Padding(padding: const EdgeInsets.only(top: 6), child: Text("${history[i].month}/${history[i].year % 100}", style: TextStyle(fontSize: 12, color: AppColors.textMuted)));
                    },
                  ),
                ),
              ),
              borderData: FlBorderData(show: false),
              lineBarsData: [
                LineChartBarData(spots: spots, isCurved: true, color: AppColors.successGreen, barWidth: 3, dotData: const FlDotData(show: true), belowBarData: BarAreaData(show: true, color: AppColors.successGreen.withOpacity(0.15))),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DeductionsPieChart extends StatelessWidget {
  const _DeductionsPieChart({required this.deductions});
  final List<DeductionItem> deductions;

  static const _palette = [AppColors.primaryBlueLight, AppColors.tDaysDot, AppColors.leaveDot, AppColors.holidayDot, AppColors.dangerRed];

  @override
  Widget build(BuildContext context) {
    if (deductions.isEmpty) {
      return Card(child: Padding(padding: EdgeInsets.all(24), child: Center(child: Text("لا توجد بيانات استقطاعات بعد".t, style: TextStyle(color: AppColors.textMuted)))));
    }
    final total = deductions.fold<double>(0, (sum, d) => sum + d.amount);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            SizedBox(
              width: 130,
              height: 130,
              child: PieChart(PieChartData(
                sectionsSpace: 2,
                centerSpaceRadius: 32,
                sections: [for (int i = 0; i < deductions.length; i++) PieChartSectionData(value: deductions[i].amount, color: _palette[i % _palette.length], title: "", radius: 20)],
              )),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (int i = 0; i < deductions.length; i++)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(
                        children: [
                          Container(width: 8, height: 8, decoration: BoxDecoration(color: _palette[i % _palette.length], shape: BoxShape.circle)),
                          const SizedBox(width: 6),
                          Expanded(child: Text(AppLocale.pick(deductions[i].labelAr, deductions[i].labelEn), style: const TextStyle(fontSize: 12.5), overflow: TextOverflow.ellipsis)),
                          Text("${((deductions[i].amount / total) * 100).toStringAsFixed(0)}%", style: TextStyle(fontSize: 12.5, color: AppColors.textMuted)),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _YearlySummaryCard extends StatelessWidget {
  const _YearlySummaryCard({required this.history});
  final List<SalaryRecord> history;

  @override
  Widget build(BuildContext context) {
    final totalNet = history.fold<double>(0, (sum, r) => sum + r.netSalary);
    final avgNet = totalNet / history.length;
    final totalDeductions = history.fold<double>(0, (sum, r) => sum + r.totalDeductions);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(child: _SummaryStat(labelAr: "متوسط الصافي".t, value: "{0} د.ل".tf([avgNet.toStringAsFixed(0)]))),
            Expanded(child: _SummaryStat(labelAr: "إجمالي الاستقطاعات".t, value: "{0} د.ل".tf([totalDeductions.toStringAsFixed(0)]))),
            Expanded(child: _SummaryStat(labelAr: "عدد الأشهر".t, value: "${history.length}")),
          ],
        ),
      ),
    );
  }
}

class _SummaryStat extends StatelessWidget {
  const _SummaryStat({required this.labelAr, required this.value});
  final String labelAr;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        Text(labelAr, textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
      ],
    );
  }
}
