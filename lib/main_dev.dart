import 'core/config/app_config.dart';
import 'main_common.dart';

/// Точка входу для середовища розробки (`dev`).
/// Запуск: `flutter run -d chrome -t lib/main_dev.dart --dart-define-from-file=.env.dev`
Future<void> main() async {
  final config = AppConfig.fromEnvironment(
    fallbackEnvironment: AppEnvironment.development,
  );
  await bootstrap(config: config);
}
