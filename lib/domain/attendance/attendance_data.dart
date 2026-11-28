import "attendance_calculator.dart";

/// بيانات حضور شهر واحد كما يُدخلها الموظف.
class AttendanceData {
  AttendanceData({
    Map<int, DayEntry>? entries,
    Set<int>? holidays,
    this.ramadanDays = 0,
    this.enable150 = true,
    this.enable200 = true,
  })  : entries = entries ?? <int, DayEntry>{},
        holidays = holidays ?? <int>{};

  final Map<int, DayEntry> entries;
  final Set<int> holidays;
  final int ramadanDays;
  final bool enable150;
  final bool enable200;

  Map<String, dynamic> toJson() => {
        "entries": {
          for (final e in entries.entries) "${e.key}": {"c": e.value.code.name, "x": e.value.extraHours},
        },
        "holidays": holidays.toList(),
        "ramadan": ramadanDays,
        "e150": enable150,
        "e200": enable200,
      };

  factory AttendanceData.fromJson(Map<String, dynamic> json) {
    final entries = <int, DayEntry>{};
    final raw = (json["entries"] ?? <String, dynamic>{}) as Map<String, dynamic>;
    raw.forEach((k, v) {
      final m = v as Map<String, dynamic>;
      final code = DayCode.values.firstWhere((c) => c.name == m["c"], orElse: () => DayCode.none);
      entries[int.parse(k)] = DayEntry(code, extraHours: (m["x"] ?? 0) as int);
    });
    return AttendanceData(
      entries: entries,
      holidays: ((json["holidays"] ?? <dynamic>[]) as List).map((e) => e as int).toSet(),
      ramadanDays: (json["ramadan"] ?? 0) as int,
      enable150: (json["e150"] ?? true) as bool,
      enable200: (json["e200"] ?? true) as bool,
    );
  }
}
