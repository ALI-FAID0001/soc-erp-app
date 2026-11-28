class EmployeeModel {
  final String employeeId;
  final String nationalId;
  final String fullNameAr;
  final String fullNameEn;
  final String jobTitle;
  final String department;

  /// نظام العمل: shift (ورديات) أو daily (يومي).
  final String system;

  /// موقع العمل: field (حقول برية) أو port (موانئ بحرية).
  final String siteType;

  /// الحالة الاجتماعية: single أو marriedNoDependents أو marriedWithDependents.
  final String maritalStatus;
  final DateTime joinDate;
  final String? photoUrl;

  final double basicSalary;
  final double productivityBonus;

  /// بدل المنطقة اليومي. القيمة 0 تعني الحساب التلقائي حسب الموقع وسنوات الخدمة.
  final double areaAllowance;
  final double excellenceAllowance;
  final double annualLeaveDays;

  EmployeeModel({
    required this.employeeId,
    this.nationalId = "",
    required this.fullNameAr,
    required this.fullNameEn,
    this.jobTitle = "",
    required this.department,
    required this.system,
    this.siteType = "field",
    this.maritalStatus = "single",
    required this.joinDate,
    this.photoUrl,
    this.basicSalary = 0,
    this.productivityBonus = 0,
    this.areaAllowance = 0,
    this.excellenceAllowance = 0,
    this.annualLeaveDays = 0,
  });

  bool get isDaily => system == "daily";

  EmployeeModel copyWith({
    String? nationalId,
    String? fullNameAr,
    String? fullNameEn,
    String? jobTitle,
    String? department,
    String? system,
    String? siteType,
    String? maritalStatus,
    DateTime? joinDate,
    double? basicSalary,
    double? productivityBonus,
    double? areaAllowance,
    double? excellenceAllowance,
    double? annualLeaveDays,
  }) =>
      EmployeeModel(
        employeeId: employeeId,
        nationalId: nationalId ?? this.nationalId,
        fullNameAr: fullNameAr ?? this.fullNameAr,
        fullNameEn: fullNameEn ?? this.fullNameEn,
        jobTitle: jobTitle ?? this.jobTitle,
        department: department ?? this.department,
        system: system ?? this.system,
        siteType: siteType ?? this.siteType,
        maritalStatus: maritalStatus ?? this.maritalStatus,
        joinDate: joinDate ?? this.joinDate,
        photoUrl: photoUrl,
        basicSalary: basicSalary ?? this.basicSalary,
        productivityBonus: productivityBonus ?? this.productivityBonus,
        areaAllowance: areaAllowance ?? this.areaAllowance,
        excellenceAllowance: excellenceAllowance ?? this.excellenceAllowance,
        annualLeaveDays: annualLeaveDays ?? this.annualLeaveDays,
      );

  factory EmployeeModel.fromJson(Map<String, dynamic> json) => EmployeeModel(
        employeeId: json["employee_id"] as String,
        nationalId: (json["national_id"] ?? "") as String,
        fullNameAr: json["full_name_ar"] as String,
        fullNameEn: json["full_name_en"] as String,
        jobTitle: (json["job_title"] ?? "") as String,
        department: json["department"] as String,
        system: (json["system"] ?? "shift") as String,
        siteType: (json["site_type"] ?? "field") as String,
        maritalStatus: (json["marital_status"] ?? "single") as String,
        joinDate: DateTime.parse(json["join_date"] as String),
        photoUrl: json["photo_url"] as String?,
        basicSalary: ((json["basic_salary"] ?? 0) as num).toDouble(),
        productivityBonus: ((json["productivity_bonus"] ?? 0) as num).toDouble(),
        areaAllowance: ((json["area_allowance"] ?? 0) as num).toDouble(),
        excellenceAllowance: ((json["excellence_allowance"] ?? 0) as num).toDouble(),
        annualLeaveDays: ((json["annual_leave_days"] ?? 0) as num).toDouble(),
      );

  Map<String, dynamic> toJson() => {
        "employee_id": employeeId,
        "national_id": nationalId,
        "full_name_ar": fullNameAr,
        "full_name_en": fullNameEn,
        "job_title": jobTitle,
        "department": department,
        "system": system,
        "site_type": siteType,
        "marital_status": maritalStatus,
        "join_date": joinDate.toIso8601String(),
        "photo_url": photoUrl,
        "basic_salary": basicSalary,
        "productivity_bonus": productivityBonus,
        "area_allowance": areaAllowance,
        "excellence_allowance": excellenceAllowance,
        "annual_leave_days": annualLeaveDays,
      };
}
