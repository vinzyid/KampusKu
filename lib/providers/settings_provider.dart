import 'package:flutter/material.dart';

import '../services/settings_service.dart';

/// Exposes saved preferences and rebuilds listeners when they change.
class SettingsProvider extends ChangeNotifier {
  SettingsProvider(this._service);

  final SettingsService _service;

  ThemeMode get themeMode => _service.themeMode;
  int get reminderDays => _service.reminderDays;
  bool get hideDoneTasks => _service.hideDoneTasks;
  String get backendUrl => _service.backendUrl;
  String? get lastEmail => _service.lastEmail;

  Future<void> setThemeMode(ThemeMode mode) async {
    await _service.setThemeMode(mode);
    notifyListeners();
  }

  Future<void> setReminderDays(int days) async {
    await _service.setReminderDays(days);
    notifyListeners();
  }

  Future<void> setHideDoneTasks(bool value) async {
    await _service.setHideDoneTasks(value);
    notifyListeners();
  }

  Future<void> setBackendUrl(String url) async {
    await _service.setBackendUrl(url);
    notifyListeners();
  }

  Future<void> rememberEmail(String email) => _service.setLastEmail(email);
}
