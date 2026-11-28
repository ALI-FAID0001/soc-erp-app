import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:go_router/go_router.dart";

import "../../core/constants/app_colors.dart";
import "../../core/router/app_router.dart";
import "../../core/widgets/sirte_logo_3d.dart";
import "../../domain/usecases/login_usecase.dart";
import "../providers/auth_provider.dart";
import "../providers/data_providers.dart";

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});
  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _employeeIdController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isLoading = false;
  bool _biometricAvailable = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _checkBiometricAvailability();
  }

  Future<void> _checkBiometricAvailability() async {
    final supported = await ref.read(biometricServiceProvider).isDeviceSupported();
    if (mounted) setState(() => _biometricAvailable = supported);
  }

  Future<void> _submitPasswordLogin() async {
    if (_employeeIdController.text.trim().isEmpty || _passwordController.text.isEmpty) {
      setState(() => _errorMessage = "الرجاء إدخال رقم الموظف وكلمة المرور");
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final loginUseCase = ref.read(loginUseCaseProvider);
    final result = await loginUseCase.loginWithPassword(employeeId: _employeeIdController.text.trim(), password: _passwordController.text);

    if (!mounted) return;

    if (result.success) {
      final canOfferBiometric = await loginUseCase.canOfferBiometricSetup();
      if (canOfferBiometric && mounted) {
        await _offerBiometricSetup(loginUseCase);
      }
      if (!mounted) return;
      ref.read(authProvider.notifier).setAuthenticated(result.employeeId!);
      context.go(AppRoutes.dashboard);
    } else {
      setState(() {
        _isLoading = false;
        _errorMessage = _messageForFailure(result.failureReason!);
      });
    }
  }

  Future<void> _offerBiometricSetup(LoginUseCase loginUseCase) async {
    final enable = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("تفعيل الدخول بالبصمة"),
        content: const Text("هل تريد استخدام البصمة أو بصمة الوجه (Face ID) لتسجيل الدخول بسرعة في المرات القادمة؟"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("لاحقًا")),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text("تفعيل")),
        ],
      ),
    );
    if (enable == true) {
      await loginUseCase.enableBiometricLogin();
    }
  }

  Future<void> _submitBiometricLogin() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final loginUseCase = ref.read(loginUseCaseProvider);
    final result = await loginUseCase.loginWithBiometrics();

    if (!mounted) return;
    if (result.success) {
      ref.read(authProvider.notifier).setAuthenticated(result.employeeId!);
      context.go(AppRoutes.dashboard);
    } else {
      setState(() {
        _isLoading = false;
        _errorMessage = _messageForFailure(result.failureReason!);
      });
    }
  }

  String _messageForFailure(LoginFailureReason reason) {
    switch (reason) {
      case LoginFailureReason.accountExists:
        return "رقم الموظف مسجّل مسبقًا";
      case LoginFailureReason.invalidCredentials:
        return "رقم الموظف أو كلمة المرور غير صحيحة";
      case LoginFailureReason.noInternetConnection:
        return "يتطلب اتصالاً بالإنترنت لتسجيل الدخول أول مرة";
      case LoginFailureReason.serverError:
        return "تعذّر الاتصال بالسيرفر، حاول لاحقًا";
      case LoginFailureReason.biometricNotAvailable:
        return "الدخول بالبصمة غير مفعّل على هذا الجهاز";
      case LoginFailureReason.biometricFailed:
        return "تعذّر التحقق من البصمة";
      case LoginFailureReason.noSavedSession:
        return "الرجاء تسجيل الدخول بكلمة المرور أولاً";
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          Positioned(
            top: -100,
            right: -90,
            child: Container(
              width: 260,
              height: 260,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [Color(0x662F5BE8), Color(0x00070F2B)]),
              ),
            ),
          ),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 12),
                  const Center(child: SirteLogo3D(size: 124, intro: false)),
                  const SizedBox(height: 28),
                  Text("مرحبًا بعودتك", textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  const Text("سجّل الدخول لعرض مرتبك", textAlign: TextAlign.center, style: TextStyle(color: AppColors.textSecondary, fontSize: 14)),
                  const SizedBox(height: 28),
                  TextField(
                    controller: _employeeIdController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: "رقم الموظف", prefixIcon: Icon(Icons.badge_outlined)),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    decoration: InputDecoration(
                      labelText: "كلمة المرور",
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility),
                        onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                      ),
                    ),
                  ),
                  if (_errorMessage != null) ...[
                    const SizedBox(height: 10),
                    Text(_errorMessage!, style: const TextStyle(color: AppColors.dangerRed, fontSize: 13.5)),
                  ],
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton(
                      onPressed: () => context.push(AppRoutes.forgotPassword),
                      child: const Text("نسيت كلمة المرور؟"),
                    ),
                  ),
                  const SizedBox(height: 4),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: AppColors.buttonGradient,
                      borderRadius: BorderRadius.circular(99),
                      boxShadow: const [BoxShadow(color: Color(0x663B6BFF), blurRadius: 24, offset: Offset(0, 10), spreadRadius: -8)],
                    ),
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.transparent, shadowColor: Colors.transparent),
                      onPressed: _isLoading ? null : _submitPasswordLogin,
                      child: _isLoading
                          ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Text("تسجيل الدخول"),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text("ليس لديك حساب؟", style: TextStyle(color: AppColors.textSecondary, fontSize: 13.5)),
                      TextButton(onPressed: () => context.push(AppRoutes.register), child: const Text("إنشاء حساب جديد")),
                    ],
                  ),
                  if (_biometricAvailable) ...[
                    const SizedBox(height: 22),
                    Row(
                      children: const [
                        Expanded(child: Divider()),
                        Padding(padding: EdgeInsets.symmetric(horizontal: 12), child: Text("أو", style: TextStyle(color: AppColors.textMuted))),
                        Expanded(child: Divider()),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Center(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(24),
                        onTap: _isLoading ? null : _submitBiometricLogin,
                        child: Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: AppColors.cardBorder),
                          ),
                          child: const Icon(Icons.fingerprint, size: 36, color: AppColors.accentCyan),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text("الدخول بالبصمة أو بصمة الوجه", textAlign: TextAlign.center, style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                  ],
                  const SizedBox(height: 24),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.cloud_done_outlined, size: 16, color: AppColors.textMuted),
                      SizedBox(width: 6),
                      Text("يعمل دون اتصال بعد أول مزامنة", style: TextStyle(color: AppColors.textMuted, fontSize: 12.5)),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
