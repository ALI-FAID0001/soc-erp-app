import "package:flutter/material.dart";
import "../../core/constants/app_brand.dart";
import "../../core/i18n/app_locale.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:go_router/go_router.dart";

import "../../core/constants/app_colors.dart";
import "../../core/router/app_router.dart";
import "../../core/security/secure_storage_service.dart";
import "../../core/widgets/sirte_logo_3d.dart";
import "../providers/auth_provider.dart";
import "../providers/data_providers.dart";

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});
  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _decideNextRoute());
  }

  Future<void> _decideNextRoute() async {
    // نترك حركة الشعار تكتمل قبل الانتقال
    final minimumSplash = Future<void>.delayed(const Duration(milliseconds: 2800));

    await Future.doWhile(() async {
      final loading = ref.read(authProvider).isLoading;
      if (loading) await Future.delayed(const Duration(milliseconds: 50));
      return loading;
    });

    await minimumSplash;
    if (!mounted) return;
    final authState = ref.read(authProvider);

    if (!authState.isAuthenticated || authState.employeeId == null) {
      context.go(AppRoutes.login);
      return;
    }

    final biometricEnabled = await SecureStorageService.isBiometricEnabled();
    if (!biometricEnabled) {
      if (mounted) context.go(AppRoutes.dashboard);
      return;
    }

    final loginUseCase = ref.read(loginUseCaseProvider);
    final result = await loginUseCase.loginWithBiometrics();

    if (!mounted) return;
    if (result.success) {
      context.go(AppRoutes.dashboard);
    } else {
      context.go(AppRoutes.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          Positioned(
            top: -90,
            right: -80,
            child: Container(
              width: 240,
              height: 240,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [Color(0x732F5BE8), Color(0x00070F2B)]),
              ),
            ),
          ),
          Positioned(
            bottom: -70,
            left: -70,
            child: Container(
              width: 220,
              height: 220,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [Color(0x591B3FB0), Color(0x00070F2B)]),
              ),
            ),
          ),
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SirteLogo3D(size: 210),
                const SizedBox(height: 48),
                Text(
                  AppLocale.pick(AppBrand.nameAr, AppBrand.nameEn),
                  style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w900, fontSize: 34, letterSpacing: 1),
                ),
                const SizedBox(height: 4),
                Text(
                  AppLocale.pick(AppBrand.taglineAr, AppBrand.taglineEn),
                  style: const TextStyle(color: AppColors.accentCyan, fontSize: 14, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 10),
                Text(
                  "شركة سرت لإنتاج وتصنيع النفط والغاز".t,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 13, height: 1.7),
                ),
                const SizedBox(height: 28),
                const SizedBox(
                  width: 120,
                  child: ClipRRect(
                    borderRadius: BorderRadius.all(Radius.circular(8)),
                    child: LinearProgressIndicator(minHeight: 4, color: AppColors.primaryBlueLight, backgroundColor: AppColors.surfaceLight),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
