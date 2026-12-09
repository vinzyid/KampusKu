import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/api_config.dart';

/// Small user preferences kept in SharedPreferences.
class SettingsService {
  SettingsService(this._prefs);

  final SharedPreferences _prefs;

  static const _themeKey = 'theme_mode';
  static const _reminderDaysKey = 'reminder_days';
  static const _hideDoneKey = 'hide_done_tasks';
  static const _backendUrlKey = 'backend_url';
  static const _lastEmailKey = 'last_email';

  static Future<SettingsService> create() async =>
      SettingsService(await SharedPreferences.getInstance());

  ThemeMode get themeMode => ThemeMode.values.firstWhere(
        (m) => m.name == _prefs.getString(_themeKey),
        orElse: () => ThemeMode.system,
      );
  Future<void> setThemeMode(ThemeMode mode) =>
      _prefs.setString(_themeKey, mode.name);

  /// How many days ahead a deadline counts as "near".
  int get reminderDays => _prefs.getInt(_reminderDaysKey) ?? 3;
  Future<void> setReminderDays(int days) =>
      _prefs.setInt(_reminderDaysKey, days);

  bool get hideDoneTasks => _prefs.getBool(_hideDoneKey) ?? false;
  Future<void> setHideDoneTasks(bool value) =>
      _prefs.setBool(_hideDoneKey, value);

  String get backendUrl =>
      _prefs.getString(_backendUrlKey) ?? ApiConfig.defaultBackendUrl;
  Future<void> setBackendUrl(String url) =>
      _prefs.setString(_backendUrlKey, url.trim().replaceAll(RegExp(r'/+$'), ''));

  String? get lastEmail => _prefs.getString(_lastEmailKey);
  Future<void> setLastEmail(String email) =>
      _prefs.setString(_lastEmailKey, email);
}
