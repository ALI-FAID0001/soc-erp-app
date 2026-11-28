import "../../core/i18n/app_locale.dart";
import "package:flutter/material.dart";
import "package:go_router/go_router.dart";

import "../../core/constants/app_colors.dart";

class ForgotPasswordScreen extends StatelessWidget {
  const ForgotPasswordScreen({super.key});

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
            "لأسباب أمنية لا يمكن تغيير كلمة المرور المنسية من داخل التطبيق.".t,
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
                  _Step(number: "1", text: "تواصل مع قسم الموارد البشرية أو تقنية المعلومات في الشركة.".t),
                  SizedBox(height: 12),
                  _Step(number: "2", text: "اذكر رقمك الوظيفي وتحقق من هويتك.".t),
                  SizedBox(height: 12),
                  _Step(number: "3", text: "ستحصل على كلمة مرور مؤقتة، ثم غيّرها من الإعدادات بعد الدخول.".t),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton(onPressed: () => context.pop(), child: Text("العودة لتسجيل الدخول".t)),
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
