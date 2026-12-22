/// تنها فایل تنظیم آدرس سرور.
/// برای تغییر: flutter run --dart-define=API_BASE=http://10.0.2.2:8000
class ApiConstants {
  ApiConstants._();

  static const String baseUrl = String.fromEnvironment(
    'API_BASE',
    defaultValue: 'https://roojino.com',
  );

  static const String apiPrefix = '/api/v2';
  static String get apiBase => '$baseUrl$apiPrefix';

  static const Duration timeout = Duration(seconds: 20);
  static const String cacheBox = 'app_cache';
  static const String tokenKey = 'token';
}
