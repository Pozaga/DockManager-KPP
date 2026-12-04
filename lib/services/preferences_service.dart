import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/category_model.dart';
import '../models/document_model.dart';

/// Сервіс для збереження локальних даних та налаштувань користувача
/// з використанням плагіна SharedPreferences (відповідно до вимог ЛР №5).
class PreferencesService {
  static const String _keyThemeMode = 'app_theme_mode';
  static const String _keyRememberedEmail = 'remembered_email';
  static const String _keyCachedUserName = 'cached_user_name';
  static const String _keyCachedUserAvatar = 'cached_user_avatar';
  static const String _keyDefaultReminderDays = 'default_reminder_days';
  static const String _keySavedDocuments = 'saved_documents_json';
  static const String _keySavedCategories = 'saved_categories_json';

  static PreferencesService? _instance;
  final SharedPreferences _prefs;

  PreferencesService._(this._prefs);

  /// Ініціалізація або отримання сінглтона сервісу
  static Future<PreferencesService> getInstance() async {
    if (_instance == null) {
      final prefs = await SharedPreferences.getInstance();
      _instance = PreferencesService._(prefs);
    }
    return _instance!;
  }

  // --- Налаштування теми застосунку ---

  ThemeMode getThemeMode() {
    final themeString = _prefs.getString(_keyThemeMode);
    switch (themeString) {
      case 'dark':
        return ThemeMode.dark;
      case 'light':
        return ThemeMode.light;
      case 'system':
      default:
        return ThemeMode.system;
    }
  }

  Future<bool> setThemeMode(ThemeMode mode) async {
    String modeString;
    switch (mode) {
      case ThemeMode.dark:
        modeString = 'dark';
        break;
      case ThemeMode.light:
        modeString = 'light';
        break;
      case ThemeMode.system:
        modeString = 'system';
        break;
    }
    return await _prefs.setString(_keyThemeMode, modeString);
  }

  // --- Збережений Email для зручного входу ---

  String? getRememberedEmail() {
    return _prefs.getString(_keyRememberedEmail);
  }

  Future<bool> setRememberedEmail(String email) async {
    return await _prefs.setString(_keyRememberedEmail, email.trim());
  }

  Future<bool> clearRememberedEmail() async {
    return await _prefs.remove(_keyRememberedEmail);
  }

  // --- Кешування даних профілю ---

  String? getCachedUserName() {
    return _prefs.getString(_keyCachedUserName);
  }

  Future<bool> setCachedUserName(String name) async {
    return await _prefs.setString(_keyCachedUserName, name.trim());
  }

  String? getCachedUserAvatar() {
    return _prefs.getString(_keyCachedUserAvatar);
  }

  Future<bool> setCachedUserAvatar(String? avatarUrl) async {
    if (avatarUrl == null || avatarUrl.isEmpty) {
      return await _prefs.remove(_keyCachedUserAvatar);
    }
    return await _prefs.setString(_keyCachedUserAvatar, avatarUrl);
  }

  // --- Налаштування сповіщень / нагадувань ---

  int getDefaultReminderDays() {
    return _prefs.getInt(_keyDefaultReminderDays) ?? 30;
  }

  Future<bool> setDefaultReminderDays(int days) async {
    return await _prefs.setInt(_keyDefaultReminderDays, days);
  }

  // --- Збереження та відновлення списку документів ---

  List<DocumentModel>? getSavedDocuments() {
    final jsonStr = _prefs.getString(_keySavedDocuments);
    if (jsonStr == null || jsonStr.isEmpty) return null;
    try {
      final List<dynamic> list = jsonDecode(jsonStr);
      return list
          .map((item) => DocumentModel.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return null;
    }
  }

  Future<bool> saveDocuments(List<DocumentModel> documents) async {
    final jsonList = documents.map((d) => d.toJson()).toList();
    return await _prefs.setString(_keySavedDocuments, jsonEncode(jsonList));
  }

  // --- Збереження та відновлення списку категорій ---

  List<CategoryModel>? getSavedCategories() {
    final jsonStr = _prefs.getString(_keySavedCategories);
    if (jsonStr == null || jsonStr.isEmpty) return null;
    try {
      final List<dynamic> list = jsonDecode(jsonStr);
      return list
          .map((item) => CategoryModel.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return null;
    }
  }

  Future<bool> saveCategories(List<CategoryModel> categories) async {
    final jsonList = categories.map((c) => c.toJson()).toList();
    return await _prefs.setString(_keySavedCategories, jsonEncode(jsonList));
  }

  /// Очищення кешу при повному виході або скиданні даних
  Future<void> clearAll() async {
    await _prefs.clear();
  }
}

