import "../../core/i18n/app_locale.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "dart:io";
import "package:go_router/go_router.dart";
import "package:image_picker/image_picker.dart";
import "package:path_provider/path_provider.dart";
import "../widgets/user_avatar.dart";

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
  String? _photo;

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
      _photo = e.photoUrl;
    }
    setState(() => _initialising = false);
  }

  double _d(TextEditingController c) => double.tryParse(c.text.replaceAll(",", ".").trim()) ?? 0;

  String? _required(String? v) => (v == null || v.trim().isEmpty) ? "هذا الحقل مطلوب".t : null;

  String? _number(String? v) {
    if (v == null || v.trim().isEmpty) return null;
    return double.tryParse(v.replaceAll(",", ".").trim()) == null ? "أدخل رقمًا صحيحًا".t : null;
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
        photoUrl: _photo,
      );

  Future<void> _pickPhoto() async {
    try {
      final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 800, maxHeight: 800, imageQuality: 85);
      if (x == null) return;
      final dir = await getApplicationDocumentsDirectory();
      final dest = "${dir.path}/avatar_${DateTime.now().millisecondsSinceEpoch}.jpg";
      await File(x.path).copy(dest);
      if (!mounted) return;
      setState(() => _photo = dest);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("تعذّر اختيار الصورة".t)));
    }
  }

  Future<void> _submit() async {
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) return;
    if (_joinDate == null) {
      setState(() => _error = "اختر تاريخ التعيين".t);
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
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("تم حفظ البيانات".t)));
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
        _error = result.failureReason == LoginFailureReason.accountExists ? "رقم الموظف مسجّل مسبقًا".t : "تعذّر إنشاء الحساب، حاول مرة أخرى".t;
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
      appBar: AppBar(title: Text(_isEdit ? "تعديل الملف الشخصي".t : "إنشاء حساب جديد".t)),
      body: _initialising
          ? const Center(child: CircularProgressIndicator(color: AppColors.primaryBlue))
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                children: [
                  _section("بيانات الموظف".t, Icons.badge_outlined, [
                    Center(
                      child: GestureDetector(
                        onTap: _pickPhoto,
                        child: Stack(
                          children: [
                            UserAvatar(path: _photo, radius: 42),
                            Positioned(
                              bottom: 0,
                              right: 0,
                              child: CircleAvatar(radius: 14, backgroundColor: AppColors.primaryBlue, child: const Icon(Icons.camera_alt, size: 15, color: Colors.white)),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Center(child: TextButton(onPressed: _pickPhoto, child: Text("اختيار صورة".t))),
                    const SizedBox(height: 14),
                    _field(_employeeId, "الرقم الوظيفي".t, enabled: !_isEdit, validator: _required, type: TextInputType.number),
                    _field(_nationalId, "الرقم الوطني".t, type: TextInputType.number),
                    _field(_nameAr, "الاسم بالعربية".t, validator: _required),
                    _field(_nameEn, "الاسم بالإنجليزية".t, validator: _required),
                    _field(_jobTitle, "المسمى الوظيفي".t, validator: _required),
                    _field(_department, "القسم".t, validator: _required),
                    InkWell(
                      onTap: _pickDate,
                      borderRadius: BorderRadius.circular(18),
                      child: InputDecorator(
                        decoration: InputDecoration(labelText: "تاريخ التعيين".t, suffixIcon: Icon(Icons.calendar_today_outlined)),
                        child: Text(_joinDate == null ? "اختر التاريخ".t : "${_joinDate!.year}-${_joinDate!.month.toString().padLeft(2, "0")}-${_joinDate!.day.toString().padLeft(2, "0")}"),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 14),
                  _section("البيانات الأساسية".t, Icons.account_balance_wallet_outlined, [
                    _field(_basic, "الراتب الأساسي".t, number: true),
                    _field(_productivity, "بدل الإنتاج".t, number: true),
                    _field(_area, "بدل المنطقة اليومي".t, number: true, helper: "اتركه فارغًا ليُحسب تلقائيًا حسب الموقع وسنوات الخدمة (الحالي: {0} د.ل)".tf([autoArea.toStringAsFixed(0)])),
                    _field(_excellence, "علاوة التميز".t, number: true),
                    _field(_leave, "أيام الإجازة السنوية".t, number: true),
                  ]),
                  const SizedBox(height: 14),
                  _section("بيانات العمل".t, Icons.work_outline, [
                    _dropdown("الحالة الاجتماعية".t, _marital, {"single": "أعزب".t, "marriedNoDependents": "متزوج لا يعول".t, "marriedWithDependents": "متزوج يعول".t}, (v) => setState(() => _marital = v)),
                    _dropdown("نظام العمل".t, _system, {"shift": "وردية (Shift)".t, "daily": "يومي (Daily)".t}, (v) => setState(() => _system = v)),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text("وردية (Shift): نظام الورديات. يومي (Daily): عمل يومي بإضافي ساعتين في اليوم.".t, style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                    ),
                    _dropdown("موقع العمل".t, _site, {"field": "حقول برية".t, "port": "موانئ بحرية".t}, (v) => setState(() => _site = v)),
                  ]),
                  if (!_isEdit) ...[
                    const SizedBox(height: 14),
                    _section("كلمة المرور".t, Icons.lock_outline, [
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: TextFormField(
                          controller: _password,
                          obscureText: _obscure,
                          validator: (v) => (v == null || v.length < 8 || !RegExp(r"[A-Za-z\u0600-\u06FF]").hasMatch(v) || !RegExp(r"[0-9]").hasMatch(v)) ? "كلمة المرور 8 أحرف على الأقل وتحتوي حرفًا ورقمًا".t : null,
                          decoration: InputDecoration(
                            labelText: "كلمة المرور".t,
                            suffixIcon: IconButton(icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility), onPressed: () => setState(() => _obscure = !_obscure)),
                          ),
                        ),
                      ),
                      TextFormField(
                        controller: _confirm,
                        obscureText: _obscure,
                        validator: (v) => v != _password.text ? "كلمتا المرور غير متطابقتين".t : null,
                        decoration: InputDecoration(labelText: "تأكيد كلمة المرور".t),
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
                          label: Text(_isEdit ? "حفظ".t : "إنشاء الحساب".t),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52), shape: const StadiumBorder()),
                          onPressed: _loading ? null : () => context.pop(),
                          child: Text("إلغاء".t),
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
