import 'app_config.dart';

/// Конфігурація хмарного файлового сховища (Завдання 8 ЛР №6, оновлено у ЛР №7).
/// Підтримує як Firebase Storage (варіант 8a), так і Supabase Storage (варіант 8b).
enum CloudStorageProvider {
  firebase,
  supabase,
}

class StorageConfig {
  StorageConfig._();

  /// URL API береться з активної конфігурації середовища (`AppConfig`).
  static String get supabaseUrl => AppConfig.current.apiBaseUrl;
  static const String supabaseAnonKey =
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Imx0ZXFxdnNvemNzanZ2Ynd1aG12Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTYzMzE2MTcsImV4cCI6MjExMTkwNzYxN30.XTrj4tO0NMdbu71SgYiC5Yo-3NT7dtXqgVAJVSFoKSo';
  static const String supabaseBucket = 'dockeeper-files';

  /// Автоматично обирає Supabase, якщо заповнені його ключі; інакше — Firebase Storage.
  static CloudStorageProvider get activeProvider =>
      (supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty)
          ? CloudStorageProvider.supabase
          : CloudStorageProvider.firebase;
}
