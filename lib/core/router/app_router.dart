import "../../core/i18n/app_locale.dart";
import "package:flutter/material.dart";
import "package:go_router/go_router.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "../../presentation/auth/splash_screen.dart";
import "../../presentation/auth/login_screen.dart";
import "../../presentation/auth/forgot_password_screen.dart";
import "../../presentation/profile/employee_form_screen.dart";
import "../../presentation/dashboard/dashboard_screen.dart";
import "../../presentation/salary/salary_details_screen.dart";
import "../../presentation/attendance/attendance_screen.dart";
import "../../presentation/deductions/deductions_screen.dart";
import "../../presentation/reports/reports_screen.dart";
import "../../presentation/profile/profile_screen.dart";
import "../../presentation/settings/settings_screen.dart";
import "../../presentation/notifications/notifications_screen.dart";
import "../../presentation/providers/auth_provider.dart";

class AppRoutes {
  AppRoutes._();
  static const splash = "/splash";
  static const login = "/login";
  static const forgotPassword = "/forgot-password";
  static const register = "/register";
  static const editProfile = "/profile/edit";
  static const dashboard = "/dashboard";
  static const salary = "/salary";
  static const attendance = "/attendance";
  static const deductions = "/deductions";
  static const reports = "/reports";
  static const profile = "/profile";
  static const settings = "/settings";
  static const notifications = "/notifications";
}

/// انتقال تلاشٍ سريع بين تبويبات الشريط السفلي (أخف من الانزلاق الافتراضي).
CustomTransitionPage<void> _fade(GoRouterState state, Widget child) => CustomTransitionPage<void>(
      key: state.pageKey,
      child: child,
      transitionDuration: const Duration(milliseconds: 160),
      reverseTransitionDuration: const Duration(milliseconds: 120),
      transitionsBuilder: (context, animation, secondary, child) => FadeTransition(opacity: animation, child: child),
    );

final appRouterProvider = Provider<GoRouter>((ref) {
  // لا نعيد بناء الراوتر عند تغيّر حالة الدخول، بل نُبلغه فقط ليعيد تقييم التوجيه.
  final refresh = ValueNotifier<int>(0);
  ref.listen<AuthState>(authProvider, (previous, next) => refresh.value++);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: refresh,
    debugLogDiagnostics: false,
    redirect: (context, state) {
      final loggingIn = state.matchedLocation == AppRoutes.login ||
          state.matchedLocation == AppRoutes.splash ||
          state.matchedLocation == AppRoutes.forgotPassword ||
          state.matchedLocation == AppRoutes.register;
      final isAuthenticated = ref.read(authProvider).isAuthenticated;
      if (!isAuthenticated && !loggingIn) return AppRoutes.login;
      if (isAuthenticated && state.matchedLocation == AppRoutes.login) return AppRoutes.dashboard;
      return null;
    },
    routes: [
      GoRoute(path: AppRoutes.splash, builder: (context, state) => const SplashScreen()),
      GoRoute(path: AppRoutes.login, builder: (context, state) => const LoginScreen()),
      GoRoute(path: AppRoutes.forgotPassword, builder: (context, state) => const ForgotPasswordScreen()),
      GoRoute(path: AppRoutes.register, builder: (context, state) => const EmployeeFormScreen(mode: EmployeeFormMode.register)),
      GoRoute(path: AppRoutes.editProfile, builder: (context, state) => const EmployeeFormScreen(mode: EmployeeFormMode.edit)),
      GoRoute(path: AppRoutes.dashboard, pageBuilder: (context, state) => _fade(state, const DashboardScreen())),
      GoRoute(path: AppRoutes.salary, pageBuilder: (context, state) => _fade(state, const SalaryDetailsScreen())),
      GoRoute(path: AppRoutes.attendance, pageBuilder: (context, state) => _fade(state, const AttendanceScreen())),
      GoRoute(path: AppRoutes.deductions, builder: (context, state) => const DeductionsScreen()),
      GoRoute(path: AppRoutes.reports, pageBuilder: (context, state) => _fade(state, const ReportsScreen())),
      GoRoute(path: AppRoutes.profile, builder: (context, state) => const ProfileScreen()),
      GoRoute(path: AppRoutes.settings, pageBuilder: (context, state) => _fade(state, const SettingsScreen())),
      GoRoute(path: AppRoutes.notifications, builder: (context, state) => const NotificationsScreen()),
    ],
    errorBuilder: (context, state) => Scaffold(body: Center(child: Text("الصفحة غير موجودة".t))),
  );
});
