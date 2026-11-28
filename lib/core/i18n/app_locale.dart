import "en_strings.dart";

/// لغة الواجهة الحالية. النصوص العربية هي الأصل، والإنجليزية تُستخرج من القاموس.
class AppLocale {
  static bool isEnglish = false;

  /// يختار النص حسب اللغة (للبيانات التي لها نسختان عربية وإنجليزية).
  static String pick(String ar, String en) => isEnglish && en.isNotEmpty ? en : ar;
}

extension TranslateX on String {
  /// ترجمة نص عربي حرفي إلى الإنجليزية عند اختيار الإنجليزية.
  String get t => AppLocale.isEnglish ? (enStrings[this] ?? this) : this;

  /// ترجمة قالب فيه {0} و{1}... ثم استبدال القيم.
  String tf(List<Object> args) {
    var s = t;
    for (var i = 0; i < args.length; i++) {
      s = s.replaceAll("{$i}", args[i].toString());
    }
    return s;
  }
}
