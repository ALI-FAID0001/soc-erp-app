class EmployeeModel {
  final String employeeId;
  final String nationalId;
  final String fullNameAr;
  final String fullNameEn;
  final String department;
  final String system;
  final DateTime joinDate;
  final String? photoUrl;

  EmployeeModel({
    required this.employeeId,
    this.nationalId = "",
    required this.fullNameAr,
    required this.fullNameEn,
    required this.department,
    required this.system,
    required this.joinDate,
    this.photoUrl,
  });

  factory EmployeeModel.fromJson(Map<String, dynamic> json) => EmployeeModel(
        employeeId: json["employee_id"] as String,
        nationalId: (json["national_id"] ?? "") as String,
        fullNameAr: json["full_name_ar"] as String,
        fullNameEn: json["full_name_en"] as String,
        department: json["department"] as String,
        system: json["system"] as String,
        joinDate: DateTime.parse(json["join_date"] as String),
        photoUrl: json["photo_url"] as String?,
      );
}
