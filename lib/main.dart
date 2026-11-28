import "dart:ui" as ui;
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:easy_localization/easy_localization.dart";
import "package:intl/date_symbol_data_local.dart";

import "core/theme/dark_theme.dart";
import "core/router/app_router.dart";
import "core/widgets/app_backdrop.dart";

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await EasyLocalization.ensureInitialized();
  await initializeDateFormatting("ar");

  runApp(
    ProviderScope(
      child: EasyLocalization(
        supportedLocales: const [Locale("ar"), Locale("en")],
        path: "assets/translations",
        startLocale: const Locale("ar"),
        fallbackLocale: const Locale("ar"),
        child: const SocErpApp(),
      ),
    ),
  );
}

class SocErpApp extends ConsumerWidget {
  const SocErpApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: "S.O.C ERP System",
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.dark,
      routerConfig: router,
      locale: context.locale,
      supportedLocales: context.supportedLocales,
      localizationsDelegates: context.localizationDelegates,
      builder: (context, child) {
        return AppBackdrop(
          child: Directionality(
            textDirection: context.locale.languageCode == "ar" ? ui.TextDirection.rtl : ui.TextDirection.ltr,
            child: child!,
          ),
        );
      },
    );
  }
}
