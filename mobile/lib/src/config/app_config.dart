enum AppMode { demo, api }

class AppConfig {
  const AppConfig({required this.mode, required this.apiBaseUrl});

  final AppMode mode;
  final String apiBaseUrl;

  bool get isDemo => mode == AppMode.demo;
  bool get isApi => mode == AppMode.api;

  String get modeBadgeLabel =>
      isDemo ? 'Demo — dữ liệu trên thiết bị' : 'API FastAPI thật';

  static AppConfig fromEnvironment() {
    const rawMode = String.fromEnvironment('APP_MODE', defaultValue: 'demo');
    const rawBaseUrl = String.fromEnvironment(
      'API_BASE_URL',
      defaultValue: 'http://localhost:8000',
    );
    final mode = rawMode.trim().toLowerCase() == 'api'
        ? AppMode.api
        : AppMode.demo;
    final cleanUrl = rawBaseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    return AppConfig(mode: mode, apiBaseUrl: cleanUrl);
  }
}
