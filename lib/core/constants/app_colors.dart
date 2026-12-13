import "package:flutter/material.dart";

/// ألوان «Mizan Ledger» — مأخوذة من DESIGN.md. بلا تدرجات ولا شفافية زجاجية.
class AppColors {
  AppColors._();

  /// يُضبط من الجذر عند تبديل الوضع الفاتح/الداكن.
  static bool isDark = false;

  static Color get background => isDark ? const Color(0xFF0E151D) : const Color(0xFFF6F1E7);
  static Color get surface => isDark ? const Color(0xFF16212C) : const Color(0xFFFFFDF8);
  static Color get surfaceLight => isDark ? const Color(0xFF1B3340) : const Color(0xFFDCE9EC);

  /// الأخضر المزرق (primary) وملحقاته — تتبدل بين الوضعين.
  static Color get primary => isDark ? const Color(0xFF5FB3C4) : const Color(0xFF0F4C5C);
  static Color get onPrimary => isDark ? const Color(0xFF0E151D) : const Color(0xFFFFFDF8);
  static Color get primaryTint => isDark ? const Color(0xFF1B3340) : const Color(0xFFDCE9EC);
  static Color get flare => isDark ? const Color(0xFFFF7A33) : const Color(0xFFC2410C);

  // ثوابت صالحة للوضعين (تُستعمل داخل const) — درجات متوسطة.
  static const Color primaryBlue = Color(0xFF2A7F93);
  static const Color primaryBlueLight = Color(0xFF3E9DB2);
  static const Color accentCyan = Color(0xFF2A7F93);

  static const Color successGreen = Color(0xFF3A9A63);
  static const Color successGreenDark = Color(0xFF1E5A3A);

  static const Color dangerRed = Color(0xFFC4453B);
  static const Color dangerRedDark = Color(0xFF8E2A24);
  static const Color sirteRed = Color(0xFFB3372F);

  static Color get textPrimary => isDark ? const Color(0xFFF2EEE6) : const Color(0xFF1B2430);
  static Color get textSecondary => isDark ? const Color(0xFFC3CBD5) : const Color(0xFF4A5461);
  static Color get textMuted => isDark ? const Color(0xFFA3AEBB) : const Color(0xFF5C6672);

  static const Color shiftDot = Color(0xFF2A7F93);
  static const Color tDaysDot = Color(0xFF3A9A63);
  static const Color leaveDot = Color(0xFFD9A441);
  static const Color holidayDot = Color(0xFFC79A3B);

  static Color get divider => isDark ? const Color(0xFF2A3846) : const Color(0xFFDDD3C0);
  static Color get cardBorder => divider;
  static const Color goldFlame = Color(0xFFC79A3B);

  // تدرجات مسطحة (لونان متطابقان) للحفاظ على التوافق مع الشيفرة القديمة.
  static const LinearGradient heroGradient = LinearGradient(colors: [Color(0xFF0F4C5C), Color(0xFF0F4C5C)]);
  static const LinearGradient buttonGradient = LinearGradient(colors: [Color(0xFFC2410C), Color(0xFFC2410C)]);
}
