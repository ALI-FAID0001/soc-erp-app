/// أرصدة الإجازات المحسوبة من أيام الحضور المحفوظة.
class LeaveBalance {
  const LeaveBalance({required this.fieldBalance, required this.annualTotal, required this.annualUsed});

  /// مجموع (أيام العمل − 14) عن كل الأشهر المحفوظة؛ موجب = أيام مستحقة للموظف.
  final int fieldBalance;

  /// رصيد الإجازة السنوية المسجَّل في الملف الشخصي.
  final double annualTotal;

  /// أيام الإجازة السنوية (V) المستخدمة هذه السنة.
  final int annualUsed;

  double get annualRemaining => annualTotal - annualUsed;
}
