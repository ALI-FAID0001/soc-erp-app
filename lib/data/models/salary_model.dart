class EarningItemModel {
  final String labelAr;
  final String labelEn;
  final double amount;

  EarningItemModel({required this.labelAr, required this.labelEn, required this.amount});

  factory EarningItemModel.fromJson(Map<String, dynamic> json) => EarningItemModel(
        labelAr: json["label_ar"] as String,
        labelEn: json["label_en"] as String,
        amount: (json["amount"] as num).toDouble(),
      );
}

class DeductionItemModel {
  final String labelAr;
  final String labelEn;
  final double? percentage;
  final double amount;

  DeductionItemModel({required this.labelAr, required this.labelEn, this.percentage, required this.amount});

  factory DeductionItemModel.fromJson(Map<String, dynamic> json) => DeductionItemModel(
        labelAr: json["label_ar"] as String,
        labelEn: json["label_en"] as String,
        percentage: (json["percentage"] as num?)?.toDouble(),
        amount: (json["amount"] as num).toDouble(),
      );
}

class SalaryModel {
  final String employeeId;
  final String payrollVersion;
  final int month;
  final int year;
  final double basicSalary;
  final double areaAllowance;
  final double otherAllowances;
  final double totalEarnings;
  final double totalDeductions;
  final double netSalary;
  final List<EarningItemModel> earnings;
  final List<DeductionItemModel> deductions;

  SalaryModel({
    required this.employeeId,
    required this.payrollVersion,
    required this.month,
    required this.year,
    required this.basicSalary,
    required this.areaAllowance,
    required this.otherAllowances,
    required this.totalEarnings,
    required this.totalDeductions,
    required this.netSalary,
    required this.earnings,
    required this.deductions,
  });

  factory SalaryModel.fromJson(Map<String, dynamic> json) => SalaryModel(
        employeeId: json["employee_id"] as String,
        payrollVersion: json["payroll_version"] as String,
        month: json["month"] as int,
        year: json["year"] as int,
        basicSalary: (json["basic_salary"] as num).toDouble(),
        areaAllowance: (json["area_allowance"] as num).toDouble(),
        otherAllowances: (json["other_allowances"] as num).toDouble(),
        totalEarnings: (json["total_earnings"] as num).toDouble(),
        totalDeductions: (json["total_deductions"] as num).toDouble(),
        netSalary: (json["net_salary"] as num).toDouble(),
        earnings: (json["earnings"] as List).map((e) => EarningItemModel.fromJson(e as Map<String, dynamic>)).toList(),
        deductions: (json["deductions"] as List).map((e) => DeductionItemModel.fromJson(e as Map<String, dynamic>)).toList(),
      );
}
