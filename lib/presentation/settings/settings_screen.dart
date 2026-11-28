import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "../../core/prefs/app_prefs.dart";
import "package:go_router/go_router.dart";

import "../../core/constants/app_colors.dart";
import "../../core/router/app_router.dart";
import "../../core/security/secure_storage_service.dart";
import "../../domain/usecases/change_password_usecase.dart";
import "../providers/auth_provider.dart";
import "../providers/data_providers.dart";
import "../widgets/bottom_nav_bar.dart";

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});
  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _biometricEnabled = false;
  bool _biometricSupported = false;
  bool _notificationsEnabled = true;
  bool _loadingPrefs = true;

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    final biometricEnabled = await SecureStorageService.isBiometricEnabled();
    final biometricSupported = await ref.read(biometricServiceProvider).isDeviceSupported();
    final notificationsEnabled = await SecureStorageService.isNotificationsEnabled();

    if (!mounted) return;
    setState(() {
      _biometricEnabled = biometricEnabled;
      _biometricSupported = biometricSupported;
      _notificationsEnabled = notificationsEnabled;
      _loadingPrefs = false;
    });
  }

  Future<void> _toggleBiometric(bool value) async {
    if (value) {
      final authenticated = await ref.read(biometricServiceProvider).authenticate(reasonAr: "وثّق هويتك لتفعيل الدخول بالبصمة");
      if (!authenticated) return;
    }
    await SecureStorageService.setBiometricEnabled(value);
    setState(() => _biometricEnabled = value);
  }

  Future<void> _toggleNotifications(bool value) async {
    await SecureStorageService.setNotificationsEnabled(value);
    setState(() => _notificationsEnabled = value);
  }

  Future<void> _changeLanguage(String code) async {
    await ref.read(langProvider.notifier).set(code);
  }

  Future<void> _showChangePasswordDialog() async {
    final currentController = TextEditingController();
    final newController = TextEditingController();
    final confirmController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    bool isSubmitting = false;
    String? errorText;

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text("تغيير كلمة المرور"),
              content: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(controller: currentController, obscureText: true, decoration: const InputDecoration(labelText: "كلمة المرور الحالية"), validator: (v) => (v == null || v.isEmpty) ? "مطلوب" : null),
                    const SizedBox(height: 8),
                    TextFormField(controller: newController, obscureText: true, decoration: const InputDecoration(labelText: "كلمة المرور الجديدة"), validator: (v) => (v == null || v.length < 6) ? "6 أحرف على الأقل" : null),
                    const SizedBox(height: 8),
                    TextFormField(controller: confirmController, obscureText: true, decoration: const InputDecoration(labelText: "تأكيد كلمة المرور الجديدة"), validator: (v) => v != newController.text ? "كلمتا المرور غير متطابقتين" : null),
                    if (errorText != null) ...[
                      const SizedBox(height: 8),
                      Text(errorText!, style: const TextStyle(color: AppColors.dangerRed, fontSize: 12)),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text("إلغاء")),
                FilledButton(
                  onPressed: isSubmitting
                      ? null
                      : () async {
                          if (!formKey.currentState!.validate()) return;
                          setDialogState(() {
                            isSubmitting = true;
                            errorText = null;
                          });

                          final employeeId = ref.read(authProvider).employeeId ?? "";
                          final useCase = ref.read(changePasswordUseCaseProvider);
                          final result = await useCase.execute(employeeId: employeeId, currentPassword: currentController.text, newPassword: newController.text);

                          if (result.success) {
                            if (context.mounted) Navigator.pop(dialogContext);
                            if (mounted) {
                              ScaffoldMessenger.of(this.context).showSnackBar(const SnackBar(content: Text("تم تغيير كلمة المرور بنجاح")));
                            }
                          } else {
                            setDialogState(() {
                              isSubmitting = false;
                              errorText = _messageForChangePasswordFailure(result.failure!);
                            });
                          }
                        },
                  child: isSubmitting
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text("حفظ"),
                ),
              ],
            );
          },
        );
      },
    );
  }

  String _messageForChangePasswordFailure(ChangePasswordFailure failure) {
    switch (failure) {
      case ChangePasswordFailure.wrongCurrentPassword:
        return "كلمة المرور الحالية غير صحيحة";
      case ChangePasswordFailure.weakPassword:
        return "كلمة المرور الجديدة قصيرة جدًا";
      case ChangePasswordFailure.noConnection:
        return "يتطلب اتصالاً بالإنترنت";
      case ChangePasswordFailure.serverError:
        return "تعذّر الاتصال بالسيرفر، حاول لاحقًا";
    }
  }

  Future<void> _showLogoutConfirmDialog() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("تسجيل الخروج"),
        content: const Text("سيتم تسجيل خروجك من هذا الجهاز، وستحتاج إلى كلمة المرور للدخول مجددًا. هل تريد المتابعة؟"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("إلغاء")),
          FilledButton(style: FilledButton.styleFrom(backgroundColor: AppColors.dangerRedDark), onPressed: () => Navigator.pop(context, true), child: const Text("تسجيل الخروج")),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final db = ref.read(appDatabaseProvider);
      await ref.read(authProvider.notifier).logout(db);
      if (mounted) context.go(AppRoutes.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = ref.watch(darkModeProvider);
    final lang = ref.watch(langProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text("الإعدادات"),
      ),
      body: _loadingPrefs
          ? const Center(child: CircularProgressIndicator(color: AppColors.primaryBlue))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _SectionCard(
                  titleAr: "المظهر",
                  children: [
                    _RowTile(
                      titleAr: "الوضع",
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _ChoiceChipButton(label: "داكن", selected: dark, onTap: () => ref.read(darkModeProvider.notifier).set(true)),
                          const SizedBox(width: 6),
                          _ChoiceChipButton(label: "فاتح", selected: !dark, onTap: () => ref.read(darkModeProvider.notifier).set(false)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _SectionCard(
                  titleAr: "اللغة",
                  children: [
                    _RowTile(
                      titleAr: "اللغة الحالية",
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _ChoiceChipButton(label: "العربية", selected: lang == "ar", onTap: () => _changeLanguage("ar")),
                          const SizedBox(width: 6),
                          _ChoiceChipButton(label: "English", selected: lang == "en", onTap: () => _changeLanguage("en")),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _SectionCard(
                  titleAr: "الأمان",
                  children: [
                    _RowTile(
                      titleAr: _biometricSupported ? "الدخول بالبصمة / Face ID" : "البصمة غير متاحة على هذا الجهاز",
                      trailing: Switch(value: _biometricEnabled, onChanged: _biometricSupported ? _toggleBiometric : null),
                    ),
                    const Divider(height: 1),
                    _RowTile(titleAr: "تغيير كلمة المرور", trailing: const Icon(Icons.chevron_left, color: AppColors.textMuted), onTap: _showChangePasswordDialog),
                  ],
                ),
                const SizedBox(height: 16),
                _SectionCard(
                  titleAr: "الإشعارات",
                  children: [
                    _RowTile(titleAr: "استقبال الإشعارات", trailing: Switch(value: _notificationsEnabled, onChanged: _toggleNotifications)),
                  ],
                ),
                const SizedBox(height: 16),
                _SectionCard(
                  titleAr: "حول التطبيق",
                  children: [
                    _RowTile(titleAr: "دليل المعدلات", trailing: Icon(Icons.chevron_left, color: AppColors.textMuted), onTap: () => context.push(AppRoutes.ratesGuide)),
                    const Divider(height: 1),
                    _RowTile(titleAr: "تعديل الملف الشخصي", trailing: Icon(Icons.chevron_left, color: AppColors.textMuted), onTap: () => context.push(AppRoutes.editProfile)),
                    const Divider(height: 1),
                    const _RowTile(titleAr: "الإصدار", trailing: Text("2.0.0")),
                    const Divider(height: 1),
                    const _RowTile(titleAr: "جميع الحقوق محفوظة لشركة سرت © 2024 S.O.C", trailing: SizedBox.shrink()),
                  ],
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.dangerRedDark),
                    onPressed: _showLogoutConfirmDialog,
                    icon: const Icon(Icons.logout),
                    label: const Text("تسجيل الخروج"),
                  ),
                ),
                const SizedBox(height: 80),
              ],
            ),
      bottomNavigationBar: const AppBottomNavBar(currentIndex: 4),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.titleAr, required this.children});
  final String titleAr;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(padding: const EdgeInsets.fromLTRB(12, 10, 12, 4), child: Text(titleAr, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textSecondary))),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _RowTile extends StatelessWidget {
  const _RowTile({required this.titleAr, required this.trailing, this.onTap});
  final String titleAr;
  final Widget trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: Row(children: [Expanded(child: Text(titleAr, style: const TextStyle(fontSize: 13.5))), trailing]),
      ),
    );
  }
}

class _ChoiceChipButton extends StatelessWidget {
  const _ChoiceChipButton({required this.label, required this.selected, required this.onTap, this.disabled = false});
  final String label;
  final bool selected;
  final bool disabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(color: selected ? AppColors.primaryBlue : AppColors.surfaceLight, borderRadius: BorderRadius.circular(8)),
        child: Text(label, style: TextStyle(fontSize: 12, fontWeight: selected ? FontWeight.w700 : FontWeight.w400, color: disabled ? AppColors.textMuted : (selected ? Colors.white : AppColors.textSecondary))),
      ),
    );
  }
}
