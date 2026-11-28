import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:go_router/go_router.dart";

import "../../core/constants/app_colors.dart";
import "../../core/router/app_router.dart";
import "../../data/models/employee_model.dart";
import "../../domain/attendance/attendance_calculator.dart";
import "../../domain/attendance/attendance_data.dart";
import "../providers/auth_provider.dart";
import "../providers/data_providers.dart";

/// شاشة حساب أيام الحضور والغياب والساعات الإضافية والراتب.
/// بيانات الموظف تُؤخذ من ملفه الشخصي، والإدخالات تُحفظ ويُحسب منها الراتب.
class AttendanceScreen extends ConsumerStatefulWidget {
  const AttendanceScreen({super.key});

  @override
  ConsumerState<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends ConsumerState<AttendanceScreen> {
  static const _calc = AttendanceCalculator();
  static List<String> get _months => [
    "يناير", "فبراير", "مارس", "أبريل", "مايو", "يونيو",
    "يوليو", "أغسطس", "سبتمبر", "أكتوبر", "نوفمبر", "ديسمبر",
  ];

  late int _year;
  late int _month;
  EmployeeModel? _profile;
  bool _saving = false;
  SiteType get _site => _profile?.siteType == "port" ? SiteType.port : SiteType.field;
  MaritalStatus get _marital => MaritalStatus.values.firstWhere((m) => m.name == _profile?.maritalStatus, orElse: () => MaritalStatus.single);
  int _defaultExtra = 0; // الساعات الدائمة: 0 أو 2 أو 4
  int _ramadan = 0;
  bool _enable150 = true;
  bool _enable200 = true;

  final Map<int, DayEntry> _entries = {};
  final Set<int> _holidays = {};

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _year = now.year;
    _month = now.month;
    _init();
  }

  Future<void> _init() async {
    final id = ref.read(authProvider).employeeId;
    if (id == null) return;
    final e = await ref.read(appDatabaseProvider).getEmployee(id);
    if (e != null && mounted) {
      setState(() {
        _profile = EmployeeModel(
          employeeId: e.employeeId,
          nationalId: e.nationalId,
          fullNameAr: e.fullNameAr,
          fullNameEn: e.fullNameEn,
          jobTitle: e.jobTitle,
          department: e.department,
          system: e.system == "daily" ? "daily" : "shift",
          siteType: e.siteType,
          maritalStatus: e.maritalStatus,
          joinDate: e.joinDate,
          basicSalary: e.basicSalary,
          productivityBonus: e.productivityBonus,
          areaAllowance: e.areaAllowance,
          excellenceAllowance: e.excellenceAllowance,
          annualLeaveDays: e.annualLeaveDays,
        );
        if (_profile!.isDaily) _defaultExtra = 2;
      });
    }
    await _loadMonth();
  }

  Future<void> _loadMonth() async {
    final id = ref.read(authProvider).employeeId;
    if (id == null) return;
    final data = await ref.read(apiServiceProvider).fetchAttendance(id, month: _month, year: _year);
    if (!mounted) return;
    setState(() {
      _entries
        ..clear()
        ..addAll(data?.entries ?? {});
      _holidays
        ..clear()
        ..addAll(data?.holidays ?? {});
      _ramadan = data?.ramadanDays ?? 0;
      _enable150 = data?.enable150 ?? true;
      _enable200 = data?.enable200 ?? true;
    });
  }

  @override
  void dispose() {
    super.dispose();
  }

  double _num(TextEditingController c) => double.tryParse(c.text.replaceAll(",", ".").trim()) ?? 0;

  void _shiftMonth(int delta) {
    setState(() {
      final d = DateTime(_year, _month + delta, 1);
      _year = d.year;
      _month = d.month;
      _entries.clear();
      _holidays.clear();
    });
    _loadMonth();
  }

  AttendanceInput _input() => AttendanceInput(
        year: _year,
        month: _month,
        site: _site,
        entries: _entries,
        holidays: _holidays,
        ramadanDays: _ramadan,
        defaultExtraHours: _defaultExtra,
        enable150: _enable150,
        enable200: _enable200,
        basicSalary: _profile?.basicSalary ?? 0,
        productivityBonus: _profile?.productivityBonus ?? 0,
        excellenceAllowance: _profile?.excellenceAllowance ?? 0,
        yearsOfService: _profile == null ? 0 : DateTime(_year, _month, 28).difference(_profile!.joinDate).inDays / 365.25,
        marital: _marital,
        dailyAreaOverride: _profile?.areaAllowance,
      );

  /// حفظ: تعبئة الأيام غير المدخلة بالرمز C (إجازة حقلية).
  Future<void> _saveFillC() async {
    final id = ref.read(authProvider).employeeId;
    if (id == null) return;
    final n = DateTime(_year, _month + 1, 0).day;
    setState(() {
      _saving = true;
      for (var d = 1; d <= n; d++) {
        final e = _entries[d];
        if (e == null || e.code == DayCode.none) _entries[d] = const DayEntry(DayCode.c);
      }
    });
    await ref.read(apiServiceProvider).saveAttendance(
          id,
          month: _month,
          year: _year,
          data: AttendanceData(entries: Map.of(_entries), holidays: Set.of(_holidays), ramadanDays: _ramadan, enable150: _enable150, enable200: _enable200),
        );
    ref.invalidate(syncStateProvider);
    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("تم الحفظ وتحديث الراتب")));
  }

  Future<void> _editDay(int day) async {
    final current = _entries[day] ?? const DayEntry(DayCode.none);
    var code = current.code;
    var extra = current.extraHours;
    var holiday = _holidays.contains(day);
    final result = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(20, 18, 20, 20 + MediaQuery.of(ctx).viewInsets.bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("يوم $day ${_months[_month - 1]}", style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: DayCode.values.map((c) {
                  return ChoiceChip(
                    label: Text(c == DayCode.none ? "بدون" : "${c.symbol}  ${c.nameAr}"),
                    selected: code == c,
                    onSelected: (_) => setSheet(() {
                      code = c;
                      if (c.isShift && extra == 0) extra = _defaultExtra;
                    }),
                  );
                }).toList(growable: false),
              ),
              if (code.isShift) ...[
                const SizedBox(height: 14),
                const Text("الساعات الإضافية", style: TextStyle(color: AppColors.textSecondary, fontSize: 12.5)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  children: [0, 1, 2, 3, 4]
                      .map((h) => ChoiceChip(label: Text("$h"), selected: extra == h, onSelected: (_) => setSheet(() => extra = h)))
                      .toList(growable: false),
                ),
              ],
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text("عطلة دينية أو وطنية", style: TextStyle(color: AppColors.textPrimary, fontSize: 13.5)),
                value: holiday,
                onChanged: (v) => setSheet(() => holiday = v),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text("تطبيق")),
              ),
            ],
          ),
        ),
      ),
    );
    if (result != true) return;
    setState(() {
      if (code == DayCode.none) {
        _entries.remove(day);
      } else {
        _entries[day] = DayEntry(code, extraHours: code.isShift ? extra : 0);
      }
      if (holiday) {
        _holidays.add(day);
      } else {
        _holidays.remove(day);
      }
    });
  }

  String _m(double v) => "${v.toStringAsFixed(3)} د.ل";

  @override
  Widget build(BuildContext context) {
    final result = _calc.calculate(_input());
    final s = result.summary;
    final p = result.pay;

    return Scaffold(
      appBar: AppBar(
        title: const Text("حساب الحضور والغياب"),
        actions: [IconButton(tooltip: "دليل المعدلات", icon: const Icon(Icons.menu_book_outlined), onPressed: () => context.push(AppRoutes.ratesGuide))],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          _card(children: [
            Row(
              children: [
                IconButton(onPressed: () => _shiftMonth(1), icon: const Icon(Icons.chevron_right)),
                Expanded(
                  child: Text("${_months[_month - 1]} $_year", textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
                ),
                IconButton(onPressed: () => _shiftMonth(-1), icon: const Icon(Icons.chevron_left)),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              _profile == null
                  ? "..."
                  : "${_profile!.fullNameAr} · ${_profile!.siteType == "port" ? "موانئ بحرية" : "حقول برية"} · ${_profile!.isDaily ? "يومي" : "وردية"}",
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
            ),
            const SizedBox(height: 6),
            Center(
              child: TextButton.icon(
                onPressed: () => context.push(AppRoutes.editProfile).then((_) => _init()),
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text("تعديل بيانات الراتب من الملف الشخصي"),
              ),
            ),
          ]),
          const SizedBox(height: 12),
          _card(children: [
            const Text("الساعات الدائمة لـ D/N", style: TextStyle(color: AppColors.textSecondary, fontSize: 12.5)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: [
                for (final h in const [0, 2, 4])
                  ChoiceChip(
                    label: Text(h == 0 ? "بدون" : "$h ساعات"),
                    selected: _defaultExtra == h,
                    onSelected: (_) => setState(() => _defaultExtra = h),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Expanded(child: Text("أيام رمضان 150% (كل يوم 7 ساعات)", style: TextStyle(color: AppColors.textPrimary, fontSize: 13))),
                IconButton(onPressed: _ramadan > 0 ? () => setState(() => _ramadan--) : null, icon: const Icon(Icons.remove_circle_outline)),
                Text("$_ramadan", style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
                IconButton(onPressed: _ramadan < 30 ? () => setState(() => _ramadan++) : null, icon: const Icon(Icons.add_circle_outline)),
              ],
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text("احتساب ساعات 150%", style: TextStyle(color: AppColors.textPrimary, fontSize: 13.5)),
              value: _enable150,
              onChanged: (v) => setState(() => _enable150 = v),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text("احتساب ساعات 200%", style: TextStyle(color: AppColors.textPrimary, fontSize: 13.5)),
              value: _enable200,
              onChanged: (v) => setState(() => _enable200 = v),
            ),
          ]),
          const SizedBox(height: 12),
          _card(children: [
            const Text("جدول أيام الشهر (اضغط على اليوم لتحديد الرمز)", style: TextStyle(color: AppColors.textSecondary, fontSize: 12.5)),
            const SizedBox(height: 10),
            _weekHeader(),
            const SizedBox(height: 6),
            _grid(s),
            const SizedBox(height: 10),
            Wrap(spacing: 12, runSpacing: 6, children: const [
              _Legend(AppColors.primaryBlue, "150%"),
              _Legend(AppColors.sirteRed, "200%"),
              _Legend(AppColors.successGreen, "بدون ساعات"),
              _Legend(AppColors.leaveDot, "إجازة"),
              _Legend(AppColors.goldFlame, "إطار ذهبي: عطلة في الموانئ"),
            ]),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: FilledButton.icon(onPressed: _saving ? null : _saveFillC, icon: const Icon(Icons.save_outlined), label: const Text("حفظ وتعبئة الفارغ بـ C"))),
                const SizedBox(width: 8),
                OutlinedButton(onPressed: () => setState(() { _entries.clear(); _holidays.clear(); }), child: const Text("مسح")),
              ],
            ),
          ]),
          const SizedBox(height: 12),
          _card(children: [
            const _Title("تقسيم الأيام والساعات"),
            _row("أيام بدون ساعات", "${s.daysNoHours}"),
            _row("أيام 150%", "${s.days150}"),
            _row("أيام 200%", "${s.days200}"),
            _row("ساعات 150%", "${s.hours150}${_ramadan > 0 ? " + ${_ramadan * 7} رمضان" : ""}"),
            _row("ساعات 200%", "${s.hours200}"),
            _row("إجمالي الأيام", "${s.totalDays}", bold: true),
            const Divider(color: AppColors.divider),
            _row("التغير في رصيد الإجازة الحقلية", "${s.fieldLeaveChange > 0 ? "+" : ""}${s.fieldLeaveChange} يوم", bold: true),
            _row("إجازات سنوية (V) هذا الشهر", "${s.annualLeaveUsed}"),
            _row("إجازات حقلية (C)", "${s.leaveDays}"),
          ]),
          const SizedBox(height: 12),
          _card(children: [
            const _Title("الحساب المالي"),
            _row("علاوة المنطقة اليومية", _m(p.dailyArea)),
            _row("علاوة المنطقة الإجمالية", _m(p.areaTotal)),
            _row("قيمة ساعات 150%", _m(p.value150)),
            _row("قيمة ساعات 200%", _m(p.value200)),
            _row("إجمالي الإضافات", _m(p.totalAdditions), bold: true),
            const Divider(color: AppColors.divider),
            _row("التأمينات الاجتماعية 5.125%", _m(p.socialSecurity)),
            _row("التضامن الاجتماعي 1%", _m(p.solidarity)),
            _row("ضريبة الدخل: الشريحة 5%", _m(p.tax1)),
            _row("ضريبة الدخل: الشريحة 10%", _m(p.tax2)),
            _row("الإعفاء الشخصي", _m(p.exemption)),
            const Divider(color: AppColors.divider),
            _row("الصافي التقديري", _m(p.net), bold: true),
          ]),
          const SizedBox(height: 10),
          const Text(
            "حسابات تقديرية وفق منطق دليل المعدلات، وقد تختلف عن الكشف الرسمي. راجع اللوائح الداخلية قبل الاعتماد.",
            style: TextStyle(color: AppColors.textMuted, fontSize: 11.5),
          ),
        ],
      ),
    );
  }

  Widget _weekHeader() {
    const names = ["سبت", "أحد", "إثن", "ثلا", "أرب", "خمي", "جمع"];
    return Row(
      children: names
          .map((n) => Expanded(child: Center(child: Text(n, style: const TextStyle(color: AppColors.textMuted, fontSize: 11.5)))))
          .toList(growable: false),
    );
  }

  Widget _grid(AttendanceSummary s) {
    final first = DateTime(_year, _month, 1);
    final offset = (first.weekday + 1) % 7; // السبت أولاً
    final cells = <Widget>[
      for (var i = 0; i < offset; i++) const SizedBox.shrink(),
      for (final r in s.days) _dayCell(r),
    ];
    return GridView.count(
      crossAxisCount: 7,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 4,
      crossAxisSpacing: 4,
      childAspectRatio: 0.82,
      children: cells,
    );
  }

  Widget _dayCell(DayResult r) {
    final day = r.date.day;
    final holiday = _holidays.contains(day);
    Color fill = AppColors.surfaceLight.withOpacity(0.45);
    if (r.code == DayCode.c || r.code == DayCode.v) {
      fill = AppColors.leaveDot.withOpacity(0.28);
    } else if (r.rate == Rate.r150) {
      fill = AppColors.primaryBlue.withOpacity(0.55);
    } else if (r.rate == Rate.r200) {
      fill = AppColors.sirteRed.withOpacity(0.55);
    } else if (r.isWorkDay) {
      fill = AppColors.successGreen.withOpacity(0.30);
    }
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => _editDay(day),
      child: Container(
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: r.goldFrame ? AppColors.goldFlame : (holiday ? AppColors.sirteRed : AppColors.cardBorder),
            width: r.goldFrame ? 2 : 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text("$day", style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
            const SizedBox(height: 2),
            Text(
              r.label.isEmpty ? "·" : r.label,
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _card({required List<Widget> children}) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
      );

  Widget _field(TextEditingController c, String label) => TextField(
        controller: c,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(labelText: label),
        onChanged: (_) => setState(() {}),
      );

  Widget _row(String k, String v, {bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Expanded(child: Text(k, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13))),
            Text(v, style: TextStyle(color: AppColors.textPrimary, fontSize: 13.5, fontWeight: bold ? FontWeight.w800 : FontWeight.w600)),
          ],
        ),
      );
}

class _Title extends StatelessWidget {
  const _Title(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(text, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
      );
}

class _Legend extends StatelessWidget {
  const _Legend(this.color, this.text);
  final Color color;
  final String text;
  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 10, height: 10, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
          const SizedBox(width: 5),
          Text(text, style: const TextStyle(color: AppColors.textMuted, fontSize: 11.5)),
        ],
      );
}
