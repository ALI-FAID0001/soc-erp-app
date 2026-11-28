import "dart:ui" as ui;
import "package:flutter/material.dart";
import "package:flutter_localizations/flutter_localizations.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:hijri/hijri_calendar.dart";
import "package:intl/date_symbol_data_local.dart";

import "core/constants/app_brand.dart";
import "core/i18n/app_locale.dart";
import "core/prefs/app_prefs.dart";
import "core/router/app_router.dart";
import "core/theme/dark_theme.dart";
import "core/constants/app_colors.dart";
import "core/widgets/app_backdrop.dart";

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppPrefs.load();
  await initializeDateFormatting("ar");
  await initializeDateFormatting("en");
  runApp(const ProviderScope(child: MizanApp()));
}

class MizanApp extends ConsumerWidget {
  const MizanApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final dark = ref.watch(darkModeProvider);
    final lang = ref.watch(langProvider);
    AppColors.isDark = dark;
    AppLocale.isEnglish = lang == "en";
    HijriCalendar.setLocal(lang == "en" ? "en" : "ar");

    // المفتاح يُعيد بناء الواجهة كلها عند تغيير المظهر أو اللغة.
    return KeyedSubtree(
      key: ValueKey("$lang-$dark"),
      child: MaterialApp.router(
        title: AppBrand.nameEn,
        debugShowCheckedModeBanner: false,
        theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
        routerConfig: router,
        locale: Locale(lang),
        supportedLocales: const [Locale("ar"), Locale("en")],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        builder: (context, child) {
          return AppBackdrop(
            child: Directionality(
              textDirection: lang == "ar" ? ui.TextDirection.rtl : ui.TextDirection.ltr,
              child: child!,
            ),
          );
        },
      ),
    );
  }
}
