import 'core/config/app_config.dart';
import 'main_common.dart';

export 'main_common.dart';

/// Стандартна точка входу (підтримує `--dart-define-from-file=.env.dev|.env.prod`).
Future<void> main() async {
  final config = AppConfig.fromEnvironment(
    fallbackEnvironment: AppEnvironment.development,
  );
  await bootstrap(config: config);
}
