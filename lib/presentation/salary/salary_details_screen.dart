import "../../core/i18n/app_locale.dart";
import "dart:typed_data";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:printing/printing.dart";

import "../../core/constants/app_colors.dart";
import "../../core/database/app_database.dart";
import "../providers/auth_provider.dart";
import "../providers/data_providers.dart";
import "../widgets/bottom_nav_bar.dart";

class _SalaryPageData {
  final Employee employee;
  final SalaryRecord salary;
  final List<EarningItem> earnings;
  final List<DeductionItem> deductions;
  _SalaryPageData({required this.employee, required this.salary, required this.earnings, required this.deductions});
}

class SalaryDetailsScreen extends ConsumerStatefulWidget {
  const SalaryDetailsScreen({super.key});
  @override
  ConsumerState<SalaryDetailsScreen> createState() => _SalaryDetailsScreenState();
}

class _SalaryDetailsScreenState extends ConsumerState<SalaryDetailsScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  bool _isExporting = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<_SalaryPageData?> _loadData() async {
    final db = ref.read(appDatabaseProvider);
    final employeeId = ref.read(authProvider).employeeId;
    if (employeeId == null) return null;

    final now = DateTime.now();
    final employee = await db.getEmployee(employeeId);
    final salary = await db.getSalaryForMonth(employeeId, now.month, now.year);
    if (employee == null || salary == null) return null;

    final earnings = await db.getEarningsForSalary(salary.id);
    final deductions = await db.getDeductionsForSalary(salary.id);
    return _SalaryPageData(employee: employee, salary: salary, earnings: earnings, deductions: deductions);
  }

  Future<void> _exportPdf(_SalaryPageData data) async {
    setState(() => _isExporting = true);
    try {
      final useCase = ref.read(exportPayslipPdfUseCaseProvider);
      final Uint8List bytes = await useCase.execute(employee: data.employee, salary: data.salary, earnings: data.earnings, deductions: data.deductions);
      await Printing.sharePdf(bytes: bytes, filename: "payslip_${data.salary.year}_${data.salary.month}.pdf");
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("تعذّر إنشاء ملف PDF، حاول مرة أخرى".t)));
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("تفاصيل الراتب".t),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.primary,
          labelColor: AppColors.textPrimary,
          unselectedLabelColor: AppColors.textMuted,
          tabs: [Tab(text: "الإجمالي\nSummary".t), Tab(text: "الإيرادات\nEarnings".t), Tab(text: "الاستقطاعات\nDeductions".t)],
        ),
      ),
      body: FutureBuilder<_SalaryPageData?>(
        future: _loadData(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: AppColors.primaryBlue));
          }
          final data = snapshot.data;
          if (data == null) {
            return Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text("لا توجد بيانات راتب متاحة لهذا الشهر بعد.\nتأكد من الاتصال بالإنترنت لمزامنة أحدث البيانات.".t, textAlign: TextAlign.center, style: TextStyle(color: AppColors.textSecondary)),
              ),
            );
          }
          return Column(
            children: [
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [_SummaryTab(data: data), _EarningsTab(items: data.earnings), _DeductionsTab(items: data.deductions)],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: ElevatedButton.icon(
                  onPressed: _isExporting ? null : () => _exportPdf(data),
                  icon: _isExporting
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.picture_as_pdf_outlined),
                  label: Text(_isExporting ? "جارِ التصدير...".t : "تصدير قسيمة الراتب PDF".t),
                ),
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: const AppBottomNavBar(currentIndex: 1),
    );
  }
}

class _SummaryTab extends ConsumerWidget {
  const _SummaryTab({required this.data});
  final _SalaryPageData data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final salary = data.salary;
    final hidden = ref.watch(balanceHiddenProvider);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _AmountRow(labelAr: "الراتب الأساسي".t, labelEn: "Basic Salary", value: salary.basicSalary),
        _AmountRow(labelAr: "علاوة المنطقة".t, labelEn: "Area Allowance", value: salary.areaAllowance),
        _AmountRow(labelAr: "علاوات أخرى".t, labelEn: "Other Allowances", value: salary.otherAllowances),
        const SizedBox(height: 8),
        const _DoubleRule(),
        _AmountRow(labelAr: "إجمالي الاستقطاعات".t, labelEn: "Total Deductions", value: salary.totalDeductions, isNegative: true),
        const SizedBox(height: 20),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(22)),
          child: Column(
            children: [
              Text("الصافي النهائي\nNet Salary".t, textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: AppColors.onPrimary)),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(hidden ? "•••••• د.ل".t : "{0} د.ل".tf([salary.netSalary.toStringAsFixed(3)]), textDirection: TextDirection.ltr, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: Colors.white)),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: Icon(hidden ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: AppColors.onPrimary),
                    onPressed: () => ref.read(balanceHiddenProvider.notifier).state = !hidden,
                  ),
                ],
              ),
              Text("LYD", style: TextStyle(fontSize: 13, color: AppColors.onPrimary)),
            ],
          ),
        ),
      ],
    );
  }
}

class _EarningsTab extends StatelessWidget {
  const _EarningsTab({required this.items});
  final List<EarningItem> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return Center(child: Text("لا توجد بنود إيرادات".t, style: TextStyle(color: AppColors.textMuted)));
    final total = items.fold<double>(0, (sum, e) => sum + e.amount);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ...items.map((e) => _AmountRow(labelAr: AppLocale.pick(e.labelAr, e.labelEn), labelEn: e.labelEn, value: e.amount)),
        const SizedBox(height: 8),
        const _DoubleRule(),
        _AmountRow(labelAr: "الإجمالي".t, labelEn: "Total Earnings", value: total, bold: true),
      ],
    );
  }
}

class _DeductionsTab extends StatelessWidget {
  const _DeductionsTab({required this.items});
  final List<DeductionItem> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return Center(child: Text("لا توجد استقطاعات".t, style: TextStyle(color: AppColors.textMuted)));
    final total = items.fold<double>(0, (sum, d) => sum + d.amount);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ...items.map((d) => _AmountRow(
              labelAr: d.percentage != null ? "${AppLocale.pick(d.labelAr, d.labelEn)} (${(d.percentage! * 100).toStringAsFixed(3)}%)" : AppLocale.pick(d.labelAr, d.labelEn),
              labelEn: d.labelEn,
              value: d.amount,
              isNegative: true,
            )),
        const SizedBox(height: 8),
        const _DoubleRule(),
        _AmountRow(labelAr: "إجمالي الاستقطاعات".t, labelEn: "Total Deductions", value: total, bold: true, isNegative: true),
      ],
    );
  }
}

class _AmountRow extends StatelessWidget {
  const _AmountRow({required this.labelAr, required this.labelEn, required this.value, this.isNegative = false, this.bold = false});
  final String labelAr;
  final String labelEn;
  final double value;
  final bool isNegative;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final color = isNegative ? AppColors.dangerRed : AppColors.textPrimary;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(labelAr, style: TextStyle(fontSize: 14, fontWeight: bold ? FontWeight.w800 : FontWeight.w500)),
                if (!AppLocale.isEnglish && labelEn.isNotEmpty) Text(labelEn, style: TextStyle(fontSize: 12.5, color: AppColors.textMuted)),
              ],
            ),
          ),
          Text("{0} د.ل".tf([value.toStringAsFixed(3)]), style: TextStyle(fontSize: 14, fontWeight: bold ? FontWeight.w800 : FontWeight.w600, color: color, fontFeatures: const [FontFeature.tabularFigures()])),
        ],
      ),
    );
  }
}

/// خط مزدوج كما في دفتر الحسابات قبل سطر الإجمالي.
class _DoubleRule extends StatelessWidget {
  const _DoubleRule();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(height: 1, color: AppColors.textPrimary),
        const SizedBox(height: 3),
        Container(height: 1, color: AppColors.textPrimary),
      ],
    );
  }
}
