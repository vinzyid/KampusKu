import 'package:flutter/foundation.dart';

import '../models/user_profile.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../services/local_db_service.dart';
import '../services/settings_service.dart';

enum AuthStatus { unknown, signedOut, signedIn }

/// Signed-in student, shared by every page.
class AuthProvider extends ChangeNotifier {
  AuthProvider(this._auth, this._localDb, this._settings) {
    _restore();
  }

  final AuthService _auth;
  final LocalDbService _localDb;
  final SettingsService _settings;

  AuthStatus status = AuthStatus.unknown;
  UserProfile? profile;
  bool busy = false;

  String? get uid => profile?.uid;

  /// Opens the app straight away when a token is saved, using the cached
  /// profile, then refreshes the profile from the server.
  Future<void> _restore() async {
    if (!await _auth.hasSession()) {
      status = AuthStatus.signedOut;
      notifyListeners();
      return;
    }
    final cached = _settings.cachedProfile;
    if (cached != null) {
      profile = UserProfile.fromJson(cached);
      status = AuthStatus.signedIn;
      notifyListeners();
    }
    try {
      await _setProfile(await _auth.me());
      status = AuthStatus.signedIn;
    } on ApiException catch (e) {
      if (!e.isNetwork || profile == null) await _endSession();
    }
    notifyListeners();
  }

  Future<void> register({
    required String name,
    required String nim,
    required String studyProgram,
    required String email,
    required String password,
  }) =>
      _run(() async {
        await _setProfile(await _auth.register(
          name: name,
          nim: nim,
          studyProgram: studyProgram,
          email: email,
          password: password,
        ));
        status = AuthStatus.signedIn;
      });

  Future<void> login(String email, String password) => _run(() async {
        await _setProfile(await _auth.login(email: email, password: password));
        status = AuthStatus.signedIn;
      });

  Future<void> updateProfile(UserProfile updated) =>
      _run(() async => _setProfile(await _auth.updateProfile(updated)));

  Future<void> logout() async {
    await _auth.logout();
    await _endSession();
    notifyListeners();
  }

  /// Called by the API client when the server rejects the saved token.
  Future<void> sessionExpired() async {
    if (status != AuthStatus.signedIn) return;
    await _auth.clearLocalSession();
    await _endSession();
    notifyListeners();
  }

  Future<void> _setProfile(UserProfile next) async {
    profile = next;
    await _settings.setCachedProfile(next.toJson());
  }

  Future<void> _endSession() async {
    final id = uid;
    profile = null;
    status = AuthStatus.signedOut;
    await _settings.setCachedProfile(null);
    if (id != null) await _localDb.clearUser(id);
  }

  Future<void> _run(Future<void> Function() action) async {
    busy = true;
    notifyListeners();
    try {
      await action();
    } finally {
      busy = false;
      notifyListeners();
    }
  }
}
