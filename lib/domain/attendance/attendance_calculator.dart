// محرك حساب أيام الحضور والغياب والساعات الإضافية.
// Dart خالص بلا اعتماد على Flutter، لتسهيل الاختبار.
// المرجع: ملف "دليل جميع المعدلات المستخدمة في التطبيق".t.

import "../../core/i18n/app_locale.dart";

enum SiteType { field, port } // حقول برية / موانئ بحرية

enum DayCode { none, d, n, w, t, tStar, dnSwap, c, v }

enum Rate { none, r150, r200 }

enum MaritalStatus { single, marriedNoDependents, marriedWithDependents }

extension DayCodeX on DayCode {
  String get symbol => switch (this) {
        DayCode.none => "",
        DayCode.d => "D",
        DayCode.n => "N",
        DayCode.w => "W",
        DayCode.t => "T",
        DayCode.tStar => "T*",
        DayCode.dnSwap => "D/N",
        DayCode.c => "C",
        DayCode.v => "V",
      };

  String get nameAr => switch (this) {
        DayCode.none => "بدون".t,
        DayCode.d => "وردية نهارية".t,
        DayCode.n => "وردية ليلية".t,
        DayCode.w => "يوم عمل عادي".t,
        DayCode.t => "ذهاب في إجازة".t,
        DayCode.tStar => "عودة من الإجازة".t,
        DayCode.dnSwap => "تبديل ورديات".t,
        DayCode.c => "إجازة حقلية".t,
        DayCode.v => "إجازة سنوية".t,
      };

  bool get isShift => this == DayCode.d || this == DayCode.n;
}

/// إدخال يوم واحد.
class DayEntry {
  const DayEntry(this.code, {this.extraHours = 0});
  final DayCode code;

  /// الساعات الإضافية المختارة لـ D/N (0 إلى 4).
  final int extraHours;
}

/// نتيجة يوم واحد بعد التصنيف.
class DayResult {
  const DayResult({
    required this.date,
    required this.code,
    required this.rate,
    required this.hours,
    required this.isWorkDay,
    required this.goldFrame,
    required this.label,
    this.autoAfterT = false,
  });

  final DateTime date;
  final DayCode code;
  final Rate rate;
  final int hours;
  final bool isWorkDay;
  final bool goldFrame;
  final String label;
  final bool autoAfterT;
}

/// مدخلات الحساب الشهري.
class AttendanceInput {
  AttendanceInput({
    required this.year,
    required this.month,
    required this.site,
    required this.entries,
    Set<int>? holidays,
    this.ramadanDays = 0,
    this.defaultExtraHours = 0,
    this.enable150 = true,
    this.enable200 = true,
    this.basicSalary = 0,
    this.productivityBonus = 0,
    this.excellenceAllowance = 0,
    this.yearsOfService = 0,
    this.marital = MaritalStatus.single,
    this.dailyAreaOverride,
  })  : holidays = holidays ?? <int>{};

  final int year;
  final int month;
  final SiteType site;

  /// رقم اليوم في الشهر (1..31) -> الإدخال.
  final Map<int, DayEntry> entries;

  /// أرقام الأيام التي هي عطلة دينية أو وطنية.
  final Set<int> holidays;
  final int ramadanDays; // 0..30
  final int defaultExtraHours;
  final bool enable150;
  final bool enable200;
  final double basicSalary;
  final double productivityBonus;
  final double excellenceAllowance;
  final double yearsOfService;
  final MaritalStatus marital;

  /// بدل المنطقة اليومي إن حدده الموظف؛ وإلا يُحسب من الموقع وسنوات الخدمة.
  final double? dailyAreaOverride;
}

class AttendanceSummary {
  const AttendanceSummary({
    required this.days,
    required this.daysNoHours,
    required this.days150,
    required this.days200,
    required this.hours150,
    required this.hours200,
    required this.totalDays,
    required this.fieldLeaveChange,
    required this.annualLeaveUsed,
    required this.leaveDays,
  });

  final List<DayResult> days;
  final int daysNoHours;
  final int days150;
  final int days200;
  final int hours150; // لا تشمل رمضان
  final int hours200;
  final int totalDays;

  /// التغير في رصيد الإجازة الحقلية = إجمالي أيام العمل - 14.
  final int fieldLeaveChange;
  final int annualLeaveUsed;
  final int leaveDays;
}

class PayBreakdown {
  const PayBreakdown({
    required this.hourly,
    required this.hourly150,
    required this.hourly200,
    required this.dailyArea,
    required this.areaTotal,
    required this.hours150Total,
    required this.value150,
    required this.value200,
    required this.totalAdditions,
    required this.socialSecurity,
    required this.solidarity,
    required this.taxableBase,
    required this.tax1,
    required this.tax2,
    required this.exemption,
    required this.net,
  });

  final double hourly;
  final double hourly150;
  final double hourly200;
  final double dailyArea;
  final double areaTotal;
  final double hours150Total; // مع رمضان
  final double value150;
  final double value200;
  final double totalAdditions;
  final double socialSecurity;
  final double solidarity;
  final double taxableBase;
  final double tax1;
  final double tax2;
  final double exemption;
  final double net;
}

class AttendanceResult {
  const AttendanceResult(this.summary, this.pay);
  final AttendanceSummary summary;
  final PayBreakdown pay;
}

class AttendanceCalculator {
  const AttendanceCalculator();

  static const int officialHours = 8;
  static const int tHoursNormal = 4;
  static const int tHoursPremium = 12;
  static const int ramadanHoursPerDay = 7;
  static const int fieldLeaveTarget = 14;
  static const double monthHours = 173;
  static const int areaDaysInRate = 22;
  static const double ssRate = 0.05125;
  static const double solidarityRate = 0.01;
  static const double taxTier1Limit = 833.33;
  static const double taxTier1Rate = 0.05;
  static const double taxTier2Rate = 0.10;

  /// الجمعة والسبت.
  static bool isWeekend(DateTime d) => d.weekday == DateTime.friday || d.weekday == DateTime.saturday;

  /// علاوة المنطقة اليومية حسب الموقع ومدة الخدمة.
  static double dailyAreaAllowance(SiteType site, double years) {
    final band = years < 5 ? 0 : (years < 10 ? 1 : (years < 15 ? 2 : 3));
    const field = [56.0, 68.0, 74.0, 81.0];
    const port = [46.0, 58.0, 65.0, 70.0];
    return (site == SiteType.field ? field : port)[band];
  }

  static double exemptionFor(MaritalStatus s) => switch (s) {
        MaritalStatus.single => 150,
        MaritalStatus.marriedNoDependents => 200,
        MaritalStatus.marriedWithDependents => 250,
      };

  static const _sup = {"0": "⁰", "1": "¹", "2": "²", "3": "³", "4": "⁴", "5": "⁵", "6": "⁶", "7": "⁷", "8": "⁸", "9": "⁹"};
  static String superscript(int n) => n.toString().split("").map((c) => _sup[c] ?? c).join();

  AttendanceResult calculate(AttendanceInput input) {
    final summary = summarize(input);
    return AttendanceResult(summary, pay(input, summary));
  }

  /// تصنيف أيام الشهر وجمع الساعات.
  AttendanceSummary summarize(AttendanceInput input) {
    final daysInMonth = DateTime(input.year, input.month + 1, 0).day;
    final hasShift = input.entries.values.any((e) => e.code.isShift);
    final results = <DayResult>[];
    final isPort = input.site == SiteType.port;

    int noHours = 0, d150 = 0, d200 = 0, h150 = 0, h200 = 0, annual = 0, leave = 0;

    // الأيام التي تلي T مباشرة (داخل نفس الشهر) ولم يُدخل لها كود.
    final afterT = <int>{};
    for (var day = 1; day < daysInMonth; day++) {
      final e = input.entries[day];
      if (e != null && e.code == DayCode.t) {
        final next = input.entries[day + 1];
        if (next == null || next.code == DayCode.none) afterT.add(day + 1);
      }
    }

    for (var day = 1; day <= daysInMonth; day++) {
      final date = DateTime(input.year, input.month, day);
      final entry = input.entries[day] ?? const DayEntry(DayCode.none);
      final code = afterT.contains(day) ? DayCode.none : entry.code;
      final holiday = input.holidays.contains(day);
      final weekend = isWeekend(date);

      var rate = Rate.none;
      var hours = 0;
      var work = false;
      var gold = false;
      var label = code.symbol;

      // هل اليوم 200% حسب نوع الموقع؟
      final premium = isPort ? holiday : (holiday || weekend);

      switch (code) {
        case DayCode.d:
        case DayCode.n:
          work = true;
          final extra = entry.extraHours.clamp(0, 4).toInt();
          if (premium) {
            rate = Rate.r200;
            hours = officialHours + extra;
            gold = isPort;
            label = "${code.symbol}${superscript(hours)}";
          } else if (extra > 0) {
            rate = Rate.r150;
            hours = extra;
            label = "${code.symbol}${superscript(extra)}";
          }
          break;
        case DayCode.w:
          work = true;
          if (premium) {
            rate = Rate.r200;
            hours = officialHours;
            gold = isPort;
            label = "W${superscript(hours)}";
          }
          break;
        case DayCode.t:
          work = true;
          if (hasShift) {
            if (premium) {
              rate = Rate.r200;
              hours = tHoursPremium;
            } else {
              rate = Rate.r150;
              hours = tHoursNormal;
            }
          }
          label = "T"; // لا تُكتب الساعات فوق T
          break;
        case DayCode.tStar:
        case DayCode.dnSwap:
          work = true;
          break;
        case DayCode.c:
        case DayCode.none:
          if (afterT.contains(day)) {
            work = true; // اليوم التالي لـ T: يوم بدون ساعات
            label = "";
          }
          if (code == DayCode.c) leave++;
          break;
        case DayCode.v:
          annual++;
          break;
      }

      if (work) {
        switch (rate) {
          case Rate.none:
            noHours++;
          case Rate.r150:
            d150++;
            h150 += hours;
          case Rate.r200:
            d200++;
            h200 += hours;
        }
      }

      results.add(DayResult(
        date: date,
        code: code,
        rate: rate,
        hours: hours,
        isWorkDay: work,
        goldFrame: gold,
        label: label,
        autoAfterT: afterT.contains(day),
      ));
    }

    final total = noHours + d150 + d200;
    return AttendanceSummary(
      days: results,
      daysNoHours: noHours,
      days150: d150,
      days200: d200,
      hours150: h150,
      hours200: h200,
      totalDays: total,
      fieldLeaveChange: total - fieldLeaveTarget,
      annualLeaveUsed: annual,
      leaveDays: leave,
    );
  }

  /// الحساب المالي (الاستحقاقات والخصومات والضريبة).
  PayBreakdown pay(AttendanceInput i, AttendanceSummary s) {
    final dailyArea = (i.dailyAreaOverride != null && i.dailyAreaOverride! > 0) ? i.dailyAreaOverride! : dailyAreaAllowance(i.site, i.yearsOfService);
    final fixed = i.basicSalary + i.productivityBonus + i.excellenceAllowance;
    final hourly = (fixed + dailyArea * areaDaysInRate) / monthHours;
    final h150 = hourly * 1.5;
    final h200 = hourly * 2;

    final areaTotal = dailyArea * s.totalDays;
    final ramadan = i.ramadanDays.clamp(0, 30).toInt();
    final hours150Total = (s.hours150 + ramadan * ramadanHoursPerDay).toDouble();
    final v150 = i.enable150 ? hours150Total * h150 : 0.0;
    final v200 = i.enable200 ? s.hours200 * h200 : 0.0;

    final totalAdditions = fixed + areaTotal + v150 + v200;
    final ss = totalAdditions * ssRate;
    final solidarityBase = fixed + areaTotal;
    final sol = solidarityBase * solidarityRate;
    final afterInsurance = totalAdditions - ss - sol;

    final base1 = afterInsurance < 0 ? 0.0 : (afterInsurance < taxTier1Limit ? afterInsurance : taxTier1Limit);
    final tax1 = base1 * taxTier1Rate;
    final exemption = exemptionFor(i.marital);
    final rem = afterInsurance - taxTier1Limit - exemption;
    final base2 = rem > 0 ? rem : 0.0;
    final tax2 = base2 * taxTier2Rate;

    final net = afterInsurance - tax1 - tax2;
    return PayBreakdown(
      hourly: hourly,
      hourly150: h150,
      hourly200: h200,
      dailyArea: dailyArea,
      areaTotal: areaTotal,
      hours150Total: hours150Total,
      value150: v150,
      value200: v200,
      totalAdditions: totalAdditions,
      socialSecurity: ss,
      solidarity: sol,
      taxableBase: afterInsurance,
      tax1: tax1,
      tax2: tax2,
      exemption: exemption,
      net: net,
    );
  }
}
