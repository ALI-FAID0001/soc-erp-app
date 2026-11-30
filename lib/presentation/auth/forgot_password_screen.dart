import "../../core/i18n/app_locale.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:go_router/go_router.dart";
import "../../core/constants/app_config.dart";
import "../../core/router/app_router.dart";
import "../providers/data_providers.dart";

import "../../core/constants/app_colors.dart";

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _id = TextEditingController();

  @override
  void dispose() {
    _id.dispose();
    super.dispose();
  }

  Future<void> _reset() async {
    final id = _id.text.trim();
    if (id.isEmpty) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text("حذف الحساب من هذا الجهاز".t),
        content: Text("سيتم حذف الحساب وكل أيام الحضور المحفوظة له نهائيًا، ثم تنشئ حسابًا جديدًا بنفس الرقم الوظيفي. لا يمكن التراجع.".t),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text("إلغاء".t)),
          FilledButton(style: FilledButton.styleFrom(backgroundColor: AppColors.dangerRedDark), onPressed: () => Navigator.pop(c, true), child: Text("حذف".t)),
        ],
      ),
    );
    if (ok != true) return;
    await ref.read(apiServiceProvider).deleteAccount(id);
    if (!mounted) return;
    context.go(AppRoutes.register);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("نسيت كلمة المرور".t),
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => context.pop()),
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 16),
          Center(
            child: Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.surfaceLight,
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: const Icon(Icons.lock_reset, size: 46, color: AppColors.accentCyan),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            "إعادة تعيين كلمة المرور".t,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          Text(
            (AppConfig.useServer ? "لا يمكن تغيير كلمة المرور المنسية من داخل التطبيق لأسباب أمنية." : "حسابك محفوظ على هذا الجهاز فقط، ولا يمكن استرجاع كلمة المرور المنسية.").t,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: AppColors.textSecondary, height: 1.7),
          ),
          const SizedBox(height: 24),
          Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (AppConfig.useServer) ...[
                    _Step(number: "1", text: "تواصل مع مسؤول النظام في الشركة.".t),
                    SizedBox(height: 12),
                    _Step(number: "2", text: "اذكر رقمك الوظيفي وتحقق من هويتك.".t),
                    SizedBox(height: 12),
                    _Step(number: "3", text: "ستحصل على كلمة مرور مؤقتة، ثم غيّرها من الإعدادات بعد الدخول.".t),
                  ] else ...[
                    _Step(number: "1", text: "اكتب رقمك الوظيفي في الحقل أدناه.".t),
                    SizedBox(height: 12),
                    _Step(number: "2", text: "احذف الحساب من هذا الجهاز (تُحذف بياناته المحفوظة).".t),
                    SizedBox(height: 12),
                    _Step(number: "3", text: "أنشئ حسابًا جديدًا بنفس الرقم الوظيفي وكلمة مرور جديدة.".t),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          if (!AppConfig.useServer) ...[
            TextField(controller: _id, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: "الرقم الوظيفي".t)),
            const SizedBox(height: 12),
            FilledButton(style: FilledButton.styleFrom(backgroundColor: AppColors.dangerRedDark), onPressed: _reset, child: Text("حذف الحساب وإنشاء حساب جديد".t)),
            const SizedBox(height: 8),
          ],
          TextButton(onPressed: () => context.pop(), child: Text("العودة لتسجيل الدخول".t)),
        ],
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.number, required this.text});
  final String number;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 26,
          height: 26,
          alignment: Alignment.center,
          decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.primaryBlue),
          child: Text(number, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
        ),
        const SizedBox(width: 12),
        Expanded(child: Text(text, style: const TextStyle(fontSize: 14, height: 1.6))),
      ],
    );
  }
}
