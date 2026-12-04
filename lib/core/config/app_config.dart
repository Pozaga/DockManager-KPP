import 'package:flutter/foundation.dart';

/// Середовища виконання застосунку DocKeeper (ЛР №7).
enum AppEnvironment {
  development,
  production,
}

/// Конфігурація середовища виконання застосунку.
/// Підтримує окремі точки входу (`lib/main_dev.dart`, `lib/main_prod.dart`)
/// та параметри `--dart-define` / `--dart-define-from-file=.env.dev|.env.prod`.
class AppConfig {
  final AppEnvironment environment;
  final String appEnv;
  final String appName;
  final String apiBaseUrl;
  final bool enableLogging;
  final bool showEnvBanner;
  final double sentryTracesSampleRate;

  const AppConfig({
    required this.environment,
    required this.appEnv,
    required this.appName,
    required this.apiBaseUrl,
    required this.enableLogging,
    required this.showEnvBanner,
    required this.sentryTracesSampleRate,
  });

  bool get isDev => environment == AppEnvironment.development;
  bool get isProd => environment == AppEnvironment.production;

  String get environmentLabel => isDev ? 'DEV' : 'PROD';

  static AppConfig _current = const AppConfig.development();

  /// Поточна активна конфігурація застосунку.
  static AppConfig get current => _current;

  /// Встановлює активну конфігурацію під час запуску застосунку.
  static void setCurrent(AppConfig config) {
    _current = config;
  }

  /// Конфігурація за замовчуванням для середовища розробки (`dev`).
  const AppConfig.development()
      : environment = AppEnvironment.development,
        appEnv = 'development',
        appName = 'DocKeeper [DEV]',
        apiBaseUrl = 'https://lteqqvsozcsjvvbwuhmv.supabase.co',
        enableLogging = true,
        showEnvBanner = true,
        sentryTracesSampleRate = 1.0;

  /// Конфігурація за замовчуванням для промислового середовища (`prod`).
  const AppConfig.production()
      : environment = AppEnvironment.production,
        appEnv = 'production',
        appName = 'DocKeeper',
        apiBaseUrl = 'https://lteqqvsozcsjvvbwuhmv.supabase.co',
        enableLogging = false,
        showEnvBanner = false,
        sentryTracesSampleRate = 0.2;

  /// Створює конфігурацію з параметрів `--dart-define` / `--dart-define-from-file`,
  /// підставляючи значення за замовчуванням для [fallbackEnvironment].
  factory AppConfig.fromEnvironment({
    AppEnvironment fallbackEnvironment = AppEnvironment.development,
  }) {
    const rawEnv = String.fromEnvironment('APP_ENV');
    final resolvedEnvironment = resolveEnvironment(
      rawEnv.isNotEmpty ? rawEnv : null,
      fallback: fallbackEnvironment,
    );
    final defaults = resolvedEnvironment == AppEnvironment.production
        ? const AppConfig.production()
        : const AppConfig.development();

    const rawAppName = String.fromEnvironment('APP_NAME');
    const rawApiBaseUrl = String.fromEnvironment('API_BASE_URL');
    const hasEnableLogging = bool.hasEnvironment('ENABLE_LOGGING');
    const defineEnableLogging = bool.fromEnvironment('ENABLE_LOGGING');
    const hasShowEnvBanner = bool.hasEnvironment('SHOW_ENV_BANNER');
    const defineShowEnvBanner = bool.fromEnvironment('SHOW_ENV_BANNER');
    const rawSampleRate = String.fromEnvironment('SENTRY_TRACES_SAMPLE_RATE');

    final parsedSampleRate = double.tryParse(rawSampleRate);

    return AppConfig(
      environment: resolvedEnvironment,
      appEnv: rawEnv.isNotEmpty ? rawEnv : defaults.appEnv,
      appName: rawAppName.isNotEmpty ? rawAppName : defaults.appName,
      apiBaseUrl: rawApiBaseUrl.isNotEmpty ? rawApiBaseUrl : defaults.apiBaseUrl,
      enableLogging:
          hasEnableLogging ? defineEnableLogging : defaults.enableLogging,
      showEnvBanner:
          hasShowEnvBanner ? defineShowEnvBanner : defaults.showEnvBanner,
      sentryTracesSampleRate:
          parsedSampleRate ?? defaults.sentryTracesSampleRate,
    );
  }

  /// Перетворює рядкове значення середовища на [AppEnvironment].
  static AppEnvironment resolveEnvironment(
    String? value, {
    AppEnvironment fallback = AppEnvironment.development,
  }) {
    switch (value?.trim().toLowerCase()) {
      case 'prod':
      case 'production':
        return AppEnvironment.production;
      case 'dev':
      case 'development':
        return AppEnvironment.development;
      default:
        return fallback;
    }
  }

  /// Виводить діагностичне повідомлення, якщо ввімкнено [enableLogging].
  void log(String message) {
    if (enableLogging) {
      debugPrint('[$environmentLabel] $message');
    }
  }
}
