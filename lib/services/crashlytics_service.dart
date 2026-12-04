import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

import '../core/config/app_config.dart';

class CrashlyticsService {
  static final CrashlyticsService _instance = CrashlyticsService._internal();
  factory CrashlyticsService() => _instance;
  CrashlyticsService._internal();

  bool _isAvailable = false;

  void init() {
    try {
      if (kIsWeb || defaultTargetPlatform == TargetPlatform.windows || defaultTargetPlatform == TargetPlatform.linux) {
        AppConfig.current.log(
            'Firebase Crashlytics не підтримується на Windows/Web/Linux. Використовується Sentry.io.');
        _isAvailable = false;
        return;
      }

      _isAvailable = true;

      FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;

      PlatformDispatcher.instance.onError = (error, stack) {
        FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
        return true;
      };
    } catch (e) {
      AppConfig.current.log('Помилка ініціалізації Firebase Crashlytics: $e');
    }
  }

  Future<void> recordError(
    dynamic exception,
    StackTrace? stack, {
    dynamic reason,
    bool fatal = false,
  }) async {
    AppConfig.current.log(
        '[Crashlytics/Sentry] recordError: $exception (fatal: $fatal, reason: $reason)');
    try {
      await Sentry.captureException(
        exception,
        stackTrace: stack,
        hint: Hint.withMap({'reason': reason?.toString() ?? ''}),
      );
    } catch (e) {
      AppConfig.current.log('[Sentry] Error capturing exception: $e');
    }

    if (_isAvailable) {
      try {
        await FirebaseCrashlytics.instance.recordError(
          exception,
          stack,
          reason: reason,
          fatal: fatal,
        );
      } catch (e) {
        AppConfig.current.log('[Crashlytics] Failed to record error: $e');
      }
    }
  }

  Future<void> log(String message) async {
    AppConfig.current.log('[Crashlytics/Sentry Log] $message');
    try {
      await Sentry.addBreadcrumb(Breadcrumb(message: message));
    } catch (e) {
      AppConfig.current.log('[Sentry] Error adding breadcrumb: $e');
    }

    if (_isAvailable) {
      try {
        await FirebaseCrashlytics.instance.log(message);
      } catch (e) {
        AppConfig.current.log('[Crashlytics] Failed to log: $e');
      }
    }
  }

  Future<void> generateTestError() async {
    try {
      throw Exception('Тестова помилка для перевірки звіту у Sentry.io / Crashlytics (Лабораторна робота №4)');
    } catch (error, stackTrace) {
      await recordError(
        error,
        stackTrace,
        reason: 'Тестовий виклик генерації помилки користувачем',
        fatal: false,
      );
    }
  }

  void forceCrash() {
    if (_isAvailable) {
      FirebaseCrashlytics.instance.crash();
    } else {
      throw Exception('Примусовий збій (Crashlytics/Sentry Mock Test)');
    }
  }
}
