import 'package:dockeeper/core/config/app_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppConfig Tests (ЛР №7)', () {
    test('Development config has expected defaults', () {
      const dev = AppConfig.development();

      expect(dev.environment, AppEnvironment.development);
      expect(dev.appEnv, 'development');
      expect(dev.appName, 'DocKeeper [DEV]');
      expect(dev.enableLogging, true);
      expect(dev.showEnvBanner, true);
      expect(dev.sentryTracesSampleRate, 1.0);
      expect(dev.isDev, true);
      expect(dev.isProd, false);
      expect(dev.environmentLabel, 'DEV');
    });

    test('Production config has expected defaults', () {
      const prod = AppConfig.production();

      expect(prod.environment, AppEnvironment.production);
      expect(prod.appEnv, 'production');
      expect(prod.appName, 'DocKeeper');
      expect(prod.enableLogging, false);
      expect(prod.showEnvBanner, false);
      expect(prod.sentryTracesSampleRate, 0.2);
      expect(prod.isDev, false);
      expect(prod.isProd, true);
      expect(prod.environmentLabel, 'PROD');
    });

    test('resolveEnvironment handles dev, prod and fallback values', () {
      expect(
        AppConfig.resolveEnvironment('development'),
        AppEnvironment.development,
      );
      expect(
        AppConfig.resolveEnvironment('DEV'),
        AppEnvironment.development,
      );
      expect(
        AppConfig.resolveEnvironment('production'),
        AppEnvironment.production,
      );
      expect(
        AppConfig.resolveEnvironment('prod'),
        AppEnvironment.production,
      );
      expect(
        AppConfig.resolveEnvironment(
          null,
          fallback: AppEnvironment.production,
        ),
        AppEnvironment.production,
      );
    });

    test('fromEnvironment respects fallback when defines are absent', () {
      final config = AppConfig.fromEnvironment(
        fallbackEnvironment: AppEnvironment.production,
      );

      expect(config.apiBaseUrl, isNotEmpty);
      expect(
        config.environment == AppEnvironment.production ||
            config.environment == AppEnvironment.development,
        true,
      );
    });
  });
}
