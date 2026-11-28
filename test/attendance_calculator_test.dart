import "package:flutter_test/flutter_test.dart";
import "package:soc_erp_app/domain/attendance/attendance_calculator.dart";

AttendanceInput _in(SiteType site, Map<int, DayEntry> e, {Set<int>? holidays, int ramadan = 0}) =>
    AttendanceInput(year: 2026, month: 3, site: site, entries: e, holidays: holidays, ramadanDays: ramadan);

// مارس 2026: 1 = الأحد، 3 = الثلاثاء، 5 = الخميس، 6 = الجمعة، 7 = السبت.
DayResult _day(AttendanceSummary s, int d) => s.days[d - 1];

void main() {
  const calc = AttendanceCalculator();

  test("حقول: D مع ساعتين يوم الثلاثاء = 2 ساعة 150% ويظهر D²", () {
    final r = _day(calc.summarize(_in(SiteType.field, {3: const DayEntry(DayCode.d, extraHours: 2)})), 3);
    expect(r.rate, Rate.r150);
    expect(r.hours, 2);
    expect(r.label, "D²");
  });

  test("حقول: D مع ساعتين يوم الجمعة = 10 ساعات 200% ويظهر D¹⁰", () {
    final r = _day(calc.summarize(_in(SiteType.field, {6: const DayEntry(DayCode.d, extraHours: 2)})), 6);
    expect(r.rate, Rate.r200);
    expect(r.hours, 10);
    expect(r.label, "D¹⁰");
    expect(r.goldFrame, false);
  });

  test("حقول: W الخميس بلا إضافي، W الجمعة 8 ساعات 200%", () {
    final s = calc.summarize(_in(SiteType.field, {5: const DayEntry(DayCode.w), 6: const DayEntry(DayCode.w)}));
    expect(_day(s, 5).rate, Rate.none);
    expect(_day(s, 6).rate, Rate.r200);
    expect(_day(s, 6).label, "W⁸");
  });

  test("موانئ: D مع ساعتين جمعة عادية = 2 ساعة 150% بلا إطار ذهبي", () {
    final r = _day(calc.summarize(_in(SiteType.port, {6: const DayEntry(DayCode.d, extraHours: 2)})), 6);
    expect(r.rate, Rate.r150);
    expect(r.hours, 2);
    expect(r.goldFrame, false);
  });

  test("موانئ: D مع ساعتين في عطلة وطنية = 10 ساعات 200% بإطار ذهبي", () {
    final r = _day(calc.summarize(_in(SiteType.port, {6: const DayEntry(DayCode.d, extraHours: 2)}, holidays: {6})), 6);
    expect(r.rate, Rate.r200);
    expect(r.hours, 10);
    expect(r.goldFrame, true);
    expect(r.label, "D¹⁰");
  });

  test("موانئ: W سبت عادي بلا إضافي، وW عطلة توافق سبتاً = W⁸ بإطار ذهبي", () {
    final s = calc.summarize(_in(SiteType.port, {7: const DayEntry(DayCode.w)}));
    expect(_day(s, 7).rate, Rate.none);
    final h = calc.summarize(_in(SiteType.port, {7: const DayEntry(DayCode.w)}, holidays: {7}));
    expect(_day(h, 7).rate, Rate.r200);
    expect(_day(h, 7).goldFrame, true);
    expect(_day(h, 7).label, "W⁸");
  });

  test("T: بدون D/N في الشهر = يوم بدون ساعات", () {
    final s = calc.summarize(_in(SiteType.field, {3: const DayEntry(DayCode.t)}));
    expect(_day(s, 3).rate, Rate.none);
    expect(_day(s, 3).label, "T");
  });

  test("T حقول: مع D/N في الشهر = 4 ساعات 150% عادي و12 ساعة 200% في الجمعة", () {
    final s = calc.summarize(_in(SiteType.field, {
      1: const DayEntry(DayCode.d),
      3: const DayEntry(DayCode.t),
      6: const DayEntry(DayCode.t),
    }));
    expect(_day(s, 3).hours, 4);
    expect(_day(s, 3).rate, Rate.r150);
    expect(_day(s, 6).hours, 12);
    expect(_day(s, 6).rate, Rate.r200);
  });

  test("اليوم التالي لـ T يُحسب يوماً بدون ساعات، ولا ينتقل لشهر جديد", () {
    final s = calc.summarize(_in(SiteType.field, {3: const DayEntry(DayCode.t), 31: const DayEntry(DayCode.t)}));
    expect(_day(s, 4).isWorkDay, true);
    expect(_day(s, 4).autoAfterT, true);
    expect(s.totalDays, 3); // 3 و4 و31
  });

  test("T* وD/N بلا ساعات إضافية", () {
    final s = calc.summarize(_in(SiteType.field, {3: const DayEntry(DayCode.tStar), 4: const DayEntry(DayCode.dnSwap)}));
    expect(s.daysNoHours, 2);
    expect(s.hours150 + s.hours200, 0);
  });

  test("إجمالي الأيام ورصيد الإجازة الحقلية (16 يوماً = +2)", () {
    final entries = {for (var d = 1; d <= 16; d++) d: const DayEntry(DayCode.w)};
    // الجمعة والسبت (6،7،13،14) في الحقول تصبح 200% لكنها تُحسب أيام عمل أيضاً.
    final s = calc.summarize(_in(SiteType.field, entries));
    expect(s.totalDays, 16);
    expect(s.fieldLeaveChange, 2);
  });

  test("V يخصم من الإجازة السنوية وC لا تُحسب عمل", () {
    final s = calc.summarize(_in(SiteType.field, {3: const DayEntry(DayCode.v), 4: const DayEntry(DayCode.c)}));
    expect(s.annualLeaveUsed, 1);
    expect(s.leaveDays, 1);
    expect(s.totalDays, 0);
  });

  test("علاوة المنطقة حسب الموقع والخدمة", () {
    expect(AttendanceCalculator.dailyAreaAllowance(SiteType.field, 3), 56);
    expect(AttendanceCalculator.dailyAreaAllowance(SiteType.field, 5), 68);
    expect(AttendanceCalculator.dailyAreaAllowance(SiteType.field, 12), 74);
    expect(AttendanceCalculator.dailyAreaAllowance(SiteType.field, 20), 81);
    expect(AttendanceCalculator.dailyAreaAllowance(SiteType.port, 3), 46);
    expect(AttendanceCalculator.dailyAreaAllowance(SiteType.port, 20), 70);
  });

  test("الحساب المالي: مثال 20 يوم عمل × 56 د.ل = 1,120 علاوة منطقة", () {
    final entries = {for (var d = 1; d <= 20; d++) d: const DayEntry(DayCode.w)};
    final input = AttendanceInput(
        year: 2026, month: 3, site: SiteType.field, entries: entries, basicSalary: 2000, yearsOfService: 2);
    final r = calc.calculate(input);
    expect(r.pay.areaTotal, 56.0 * r.summary.totalDays);
    expect(r.pay.hourly, closeTo((2000 + 56 * 22) / 173, 1e-9));
    expect(r.pay.socialSecurity, closeTo(r.pay.totalAdditions * 0.05125, 1e-9));
    expect(r.pay.net, lessThan(r.pay.totalAdditions));
  });

  test("رمضان: 7 ساعات لكل يوم بسعر 150% ويُوقف المفتاح قيمتها", () {
    final on = calc.calculate(AttendanceInput(
        year: 2026, month: 3, site: SiteType.field, entries: {}, ramadanDays: 2, basicSalary: 1730));
    expect(on.pay.hours150Total, 14);
    expect(on.pay.value150, closeTo(14 * on.pay.hourly150, 1e-9));
    final off = calc.calculate(AttendanceInput(
        year: 2026, month: 3, site: SiteType.field, entries: {}, ramadanDays: 2, basicSalary: 1730, enable150: false));
    expect(off.pay.value150, 0);
  });

  test("الضريبة: الشريحة الأولى 5% من أول 833.33 والثانية بعد الإعفاء", () {
    final r = calc.calculate(AttendanceInput(
        year: 2026, month: 3, site: SiteType.field, entries: {}, basicSalary: 3000, marital: MaritalStatus.single));
    final after = r.pay.taxableBase;
    expect(r.pay.tax1, closeTo(833.33 * 0.05, 1e-9));
    expect(r.pay.tax2, closeTo((after - 833.33 - 150) * 0.10, 1e-9));
  });
}
