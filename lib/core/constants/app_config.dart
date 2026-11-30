/// عنوان الخادم يُمرَّر وقت البناء: --dart-define=API_BASE_URL=https://example.com
/// إن كان فارغًا يعمل التطبيق محليًا على الهاتف بدون خادم.
class AppConfig {
  static const String apiBaseUrl = String.fromEnvironment("API_BASE_URL", defaultValue: "");
  static bool get useServer => apiBaseUrl.isNotEmpty;
}
