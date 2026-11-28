import "../../core/i18n/app_locale.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "../constants/app_colors.dart";
import "../i18n/app_locale.dart";
import "../security/secure_storage_service.dart";

/// تفضيلات المظهر واللغة، تُحمَّل قبل تشغيل الواجهة وتُحفظ عند التغيير.
class AppPrefs {
  static const _kDark = "pref_dark";
  static const _kLang = "pref_lang";

  static Future<void> load() async {
    final dark = await SecureStorageService.readValue(_kDark);
    final lang = await SecureStorageService.readValue(_kLang);
    AppColors.isDark = dark != "false";
    AppLocale.isEnglish = lang == "en";
  }

  static Future<void> saveDark(bool value) => SecureStorageService.writeValue(_kDark, value.toString());
  static Future<void> saveLang(String code) => SecureStorageService.writeValue(_kLang, code);
}

class DarkModeNotifier extends StateNotifier<bool> {
  DarkModeNotifier() : super(AppColors.isDark);

  Future<void> set(bool dark) async {
    AppColors.isDark = dark;
    state = dark;
    await AppPrefs.saveDark(dark);
  }
}

final darkModeProvider = StateNotifierProvider<DarkModeNotifier, bool>((ref) => DarkModeNotifier());

class LangNotifier extends StateNotifier<String> {
  LangNotifier() : super(AppLocale.isEnglish ? "en" : "ar");

  Future<void> set(String code) async {
    AppLocale.isEnglish = code == "en";
    state = code;
    await AppPrefs.saveLang(code);
  }
}

final langProvider = StateNotifierProvider<LangNotifier, String>((ref) => LangNotifier());
