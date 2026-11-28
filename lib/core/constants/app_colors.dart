import "package:flutter/material.dart";

class AppColors {
  AppColors._();

  /// يُضبط من الجذر عند تبديل الوضع الفاتح/الداكن.
  static bool isDark = true;

  static Color get background => isDark ? const Color(0xFF070F2B) : const Color(0xFFEAF1FF);
  static Color get surface => isDark ? const Color(0xFF111C45) : const Color(0xFFFFFFFF);
  static Color get surfaceLight => isDark ? const Color(0xFF1B2B66) : const Color(0xFFDFE8FF);

  static const Color primaryBlue = Color(0xFF2F5BE8);
  static const Color primaryBlueLight = Color(0xFF7FA6FF);
  static const Color accentCyan = Color(0xFF7FD3FF);

  static const Color successGreen = Color(0xFF3FD6A0);
  static const Color successGreenDark = Color(0xFF0F4D44);

  static const Color dangerRed = Color(0xFFFF6B78);
  static const Color dangerRedDark = Color(0xFF8E1B2A);
  static const Color sirteRed = Color(0xFFE0394A);

  static Color get textPrimary => isDark ? const Color(0xFFEEF3FF) : const Color(0xFF0B1B52);
  static Color get textSecondary => isDark ? const Color(0xFFB4C2E8) : const Color(0xFF38467A);
  static Color get textMuted => isDark ? const Color(0xFF8E9DCB) : const Color(0xFF6673A3);

  static const Color shiftDot = Color(0xFF4F86FF);
  static const Color tDaysDot = Color(0xFF3FD6A0);
  static const Color leaveDot = Color(0xFFF4BD5A);
  static const Color holidayDot = Color(0xFFE0394A);

  static Color get divider => isDark ? const Color(0xFF22306B) : const Color(0xFFD3DDF6);
  static Color get cardBorder => isDark ? const Color(0x24FFFFFF) : const Color(0x260B1B52);
  static const Color goldFlame = Color(0xFFF2A93B);

  static const LinearGradient heroGradient = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [Color(0xFF4F7DFF), Color(0xFF22389A)],
  );

  static const LinearGradient buttonGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF5B93FF), Color(0xFF2A52E0)],
  );
}
