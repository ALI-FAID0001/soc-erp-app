import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:go_router/go_router.dart";

import "../../core/constants/app_colors.dart";
import "../../core/router/app_router.dart";
import "../../data/models/employee_model.dart";
import "../../domain/attendance/attendance_calculator.dart";
import "../../domain/usecases/login_usecase.dart";
import "../providers/auth_provider.dart";
import "../providers/data_providers.dart";

enum EmployeeFormMode { register, edit }

/// نموذج بيانات الموظف الكامل: يُستخدم لإنشاء حساب جديد ولتعديل الملف الشخصي.
class EmployeeFormScreen extends ConsumerStatefulWidget {
  const EmployeeFormScreen({super.key, required this.mode});
  final EmployeeFormMode mode;

  @override
  ConsumerState<EmployeeFormScreen> createState() => _EmployeeFormScreenState();
}

class _EmployeeFormScreenState extends ConsumerState<EmployeeFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _employeeId = TextEditingController();
  final _nationalId = TextEditingController();
  final _nameAr = TextEditingController();
  final _nameEn = TextEditingController();
  final _jobTitle = TextEditingController();
  final _department = TextEditingController();
  final _basic = TextEditingController();
  final _productivity = TextEditingController();
  final _area = TextEditingController();
  final _excellence = TextEditingController();
  final _leave = TextEditingController(text: "0");
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  String _marital = "single";
  String _system = "shift";
  String _site = "field";
  DateTime? _joinDate;
  bool _obscure = true;
  bool _loading = false;
  bool _initialising = false;
  String? _error;

  bool get _isEdit => widget.mode == EmployeeFormMode.edit;

  @override
  void initState() {
    super.initState();
    if (_isEdit) _loadExisting();
  }

  @override
  void dispose() {
    for (final c in [_employeeId, _nationalId, _nameAr, _nameEn, _jobTitle, _department, _basic, _productivity, _area, _excellence, _leave, _password, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  String _num(double v) => v == 0 ? "" : (v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toString());

  Future<void> _loadExisting() async {
    setState(() => _initialising = true);
    final id = ref.read(authProvider).employeeId;
    final e = id == null ? null : await ref.read(appDatabaseProvider).getEmployee(id);
    if (!mounted) return;
    if (e != null) {
      _employeeId.text = e.employeeId;
      _nationalId.text = e.nationalId;
      _nameAr.text = e.fullNameAr;
      _nameEn.text = e.fullNameEn;
      _jobTitle.text = e.jobTitle;
      _department.text = e.department;
      _basic.text = _num(e.basicSalary);
      _productivity.text = _num(e.productivityBonus);
      _area.text = _num(e.areaAllowance);
      _excellence.text = _num(e.excellenceAllowance);
      _leave.text = _num(e.annualLeaveDays).isEmpty ? "0" : _num(e.annualLeaveDays);
      _marital = const ["single", "marriedNoDependents", "marriedWithDependents"].contains(e.maritalStatus) ? e.maritalStatus : "single";
      _system = e.system == "daily" ? "daily" : "shift";
      _site = e.siteType == "port" ? "port" : "field";
      _joinDate = e.joinDate;
    }
    setState(() => _initialising = false);
  }

  double _d(TextEditingController c) => double.tryParse(c.text.replaceAll(",", ".").trim()) ?? 0;

  String? _required(String? v) => (v == null || v.trim().isEmpty) ? "هذا الحقل مطلوب" : null;

  String? _number(String? v) {
    if (v == null || v.trim().isEmpty) return null;
    return double.tryParse(v.replaceAll(",", ".").trim()) == null ? "أدخل رقمًا صحيحًا" : null;
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _joinDate ?? DateTime(now.year - 3, now.month, 1),
      firstDate: DateTime(1975),
      lastDate: now,
    );
    if (picked != null) setState(() => _joinDate = picked);
  }

  EmployeeModel _build() => EmployeeModel(
        employeeId: _employeeId.text.trim(),
        nationalId: _nationalId.text.trim(),
        fullNameAr: _nameAr.text.trim(),
        fullNameEn: _nameEn.text.trim(),
        jobTitle: _jobTitle.text.trim(),
        department: _department.text.trim(),
        system: _system,
        siteType: _site,
        maritalStatus: _marital,
        joinDate: _joinDate!,
        basicSalary: _d(_basic),
        productivityBonus: _d(_productivity),
        areaAllowance: _d(_area),
        excellenceAllowance: _d(_excellence),
        annualLeaveDays: _d(_leave),
      );

  Future<void> _submit() async {
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) return;
    if (_joinDate == null) {
      setState(() => _error = "اختر تاريخ التعيين");
      return;
    }
    setState(() => _loading = true);
    final useCase = ref.read(loginUseCaseProvider);
    final profile = _build();

    if (_isEdit) {
      await useCase.updateProfile(profile);
      ref.invalidate(syncStateProvider);
      if (!mounted) return;
      context.pop();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("تم حفظ البيانات")));
      return;
    }

    final result = await useCase.register(profile: profile, password: _password.text);
    if (!mounted) return;
    if (result.success) {
      ref.read(authProvider.notifier).setAuthenticated(result.employeeId!);
      context.go(AppRoutes.dashboard);
    } else {
      setState(() {
        _loading = false;
        _error = result.failureReason == LoginFailureReason.accountExists ? "رقم الموظف مسجّل مسبقًا" : "تعذّر إنشاء الحساب، حاول مرة أخرى";
      });
    }
  }

  Widget _section(String title, IconData icon, List<Widget> children) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              Icon(icon, color: AppColors.primaryBlueLight, size: 20),
              const SizedBox(width: 8),
              Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
            ]),
            const SizedBox(height: 14),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _field(TextEditingController c, String label,
      {bool number = false, bool enabled = true, String? Function(String?)? validator, String? helper, TextInputType? type}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: c,
        enabled: enabled,
        keyboardType: type ?? (number ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text),
        validator: validator ?? (number ? _number : null),
        decoration: InputDecoration(labelText: label, helperText: helper, helperMaxLines: 2),
      ),
    );
  }

  Widget _dropdown(String label, String value, Map<String, String> items, ValueChanged<String> onChanged) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<String>(
        value: value,
        isExpanded: true,
        decoration: InputDecoration(labelText: label),
        items: items.entries.map((e) => DropdownMenuItem(value: e.key, child: Text(e.value))).toList(),
        onChanged: (v) {
          if (v != null) onChanged(v);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final years = _joinDate == null ? 0.0 : DateTime.now().difference(_joinDate!).inDays / 365.25;
    final autoArea = AttendanceCalculator.dailyAreaAllowance(_site == "port" ? SiteType.port : SiteType.field, years);

    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? "تعديل الملف الشخصي" : "إنشاء حساب جديد")),
      body: _initialising
          ? const Center(child: CircularProgressIndicator(color: AppColors.primaryBlue))
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                children: [
                  _section("بيانات الموظف", Icons.badge_outlined, [
                    Center(
                      child: CircleAvatar(radius: 38, backgroundColor: AppColors.surfaceLight, child: Icon(Icons.person, size: 42, color: AppColors.textSecondary)),
                    ),
                    const SizedBox(height: 14),
                    _field(_employeeId, "الرقم الوظيفي", enabled: !_isEdit, validator: _required, type: TextInputType.number),
                    _field(_nationalId, "الرقم الوطني", type: TextInputType.number),
                    _field(_nameAr, "الاسم بالعربية", validator: _required),
                    _field(_nameEn, "الاسم بالإنجليزية", validator: _required),
                    _field(_jobTitle, "المسمى الوظيفي", validator: _required),
                    _field(_department, "القسم", validator: _required),
                    InkWell(
                      onTap: _pickDate,
                      borderRadius: BorderRadius.circular(18),
                      child: InputDecorator(
                        decoration: const InputDecoration(labelText: "تاريخ التعيين", suffixIcon: Icon(Icons.calendar_today_outlined)),
                        child: Text(_joinDate == null ? "اختر التاريخ" : "${_joinDate!.year}-${_joinDate!.month.toString().padLeft(2, "0")}-${_joinDate!.day.toString().padLeft(2, "0")}"),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 14),
                  _section("البيانات الأساسية", Icons.account_balance_wallet_outlined, [
                    _field(_basic, "الراتب الأساسي", number: true),
                    _field(_productivity, "بدل الإنتاج", number: true),
                    _field(_area, "بدل المنطقة اليومي", number: true, helper: "اتركه فارغًا ليُحسب تلقائيًا حسب الموقع وسنوات الخدمة (الحالي: ${autoArea.toStringAsFixed(0)} د.ل)"),
                    _field(_excellence, "علاوة التميز", number: true),
                    _field(_leave, "أيام الإجازة السنوية", number: true),
                  ]),
                  const SizedBox(height: 14),
                  _section("بيانات العمل", Icons.work_outline, [
                    _dropdown("الحالة الاجتماعية", _marital, const {"single": "أعزب", "marriedNoDependents": "متزوج لا يعول", "marriedWithDependents": "متزوج يعول"}, (v) => setState(() => _marital = v)),
                    _dropdown("نظام العمل", _system, const {"shift": "وردية (Shift)", "daily": "يومي (Daily)"}, (v) => setState(() => _system = v)),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text("وردية (Shift): نظام الورديات. يومي (Daily): عمل يومي بإضافي ساعتين في اليوم.", style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                    ),
                    _dropdown("موقع العمل", _site, const {"field": "حقول برية", "port": "موانئ بحرية"}, (v) => setState(() => _site = v)),
                  ]),
                  if (!_isEdit) ...[
                    const SizedBox(height: 14),
                    _section("كلمة المرور", Icons.lock_outline, [
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: TextFormField(
                          controller: _password,
                          obscureText: _obscure,
                          validator: (v) => (v == null || v.length < 6) ? "كلمة المرور 6 أحرف على الأقل" : null,
                          decoration: InputDecoration(
                            labelText: "كلمة المرور",
                            suffixIcon: IconButton(icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility), onPressed: () => setState(() => _obscure = !_obscure)),
                          ),
                        ),
                      ),
                      TextFormField(
                        controller: _confirm,
                        obscureText: _obscure,
                        validator: (v) => v != _password.text ? "كلمتا المرور غير متطابقتين" : null,
                        decoration: const InputDecoration(labelText: "تأكيد كلمة المرور"),
                      ),
                    ]),
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(_error!, style: const TextStyle(color: AppColors.dangerRed, fontSize: 13.5)),
                  ],
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: ElevatedButton.icon(
                          onPressed: _loading ? null : _submit,
                          icon: _loading
                              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                              : const Icon(Icons.save_outlined),
                          label: Text(_isEdit ? "حفظ" : "إنشاء الحساب"),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52), shape: const StadiumBorder()),
                          onPressed: _loading ? null : () => context.pop(),
                          child: const Text("إلغاء"),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
    );
  }
}
