import 'core/config/app_config.dart';
import 'main_common.dart';

/// Точка входу для промислового середовища (`prod`).
/// Запуск: `flutter run -d chrome -t lib/main_prod.dart --dart-define-from-file=.env.prod`
Future<void> main() async {
  final config = AppConfig.fromEnvironment(
    fallbackEnvironment: AppEnvironment.production,
  );
  await bootstrap(config: config);
}
