class AppConfig {
  AppConfig._();

  static const String appName = 'Apnaa ERP';
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://erp.apnaa.in/api/v1',
  );
  static const Duration connectTimeout = Duration(seconds: 20);
  static const Duration receiveTimeout = Duration(seconds: 30);
}
