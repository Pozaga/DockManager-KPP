import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../core/config/app_config.dart';

class AnalyticsService {
  static final AnalyticsService _instance = AnalyticsService._internal();
  factory AnalyticsService() => _instance;
  AnalyticsService._internal();

  FirebaseAnalytics? _analytics;

  void init() {
    try {
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.windows) {
        AppConfig.current.log(
            'Firebase Analytics не підтримується на Windows. Працює в mock-режимі.');
        return;
      }
      _analytics = FirebaseAnalytics.instance;
    } catch (e) {
      AppConfig.current.log('Помилка ініціалізації Firebase Analytics: $e');
    }
  }

  NavigatorObserver? get navigatorObserver {
    if (_analytics != null) {
      return FirebaseAnalyticsObserver(analytics: _analytics!);
    }
    return null;
  }

  Future<void> logLogin({String method = 'email_password'}) async {
    try {
      await _analytics?.logLogin(loginMethod: method);
      AppConfig.current.log('[Analytics] Подія входу: loginMethod=$method');
    } catch (e) {
      AppConfig.current.log('[Analytics] Error logging login: $e');
    }
  }

  Future<void> logSignUp({String method = 'email_password'}) async {
    try {
      await _analytics?.logSignUp(signUpMethod: method);
      AppConfig.current
          .log('[Analytics] Подія реєстрації: signUpMethod=$method');
    } catch (e) {
      AppConfig.current.log('[Analytics] Error logging sign up: $e');
    }
  }

  Future<void> logScreenView(String screenName) async {
    try {
      await _analytics?.logScreenView(screenName: screenName);
      AppConfig.current.log('[Analytics] Перегляд екрана: $screenName');
    } catch (e) {
      AppConfig.current.log('[Analytics] Error logging screen view: $e');
    }
  }

  Future<void> logEvent({
    required String name,
    Map<String, Object>? parameters,
  }) async {
    try {
      await _analytics?.logEvent(name: name, parameters: parameters);
      AppConfig.current.log('[Analytics] Власна подія: $name $parameters');
    } catch (e) {
      AppConfig.current.log('[Analytics] Error logging event $name: $e');
    }
  }
}
