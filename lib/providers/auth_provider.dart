import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/user_profile.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../services/local_db_service.dart';
import '../services/settings_service.dart';

enum AuthStatus { unknown, signedOut, signedIn }

/// Signed-in student, shared by every page. Firebase Authentication keeps
/// the session; the profile lives in Firestore at users/{uid}.
class AuthProvider extends ChangeNotifier {
  AuthProvider(this._auth, this._firestore, this._localDb, this._settings) {
    _sub = _auth.authChanges().listen(_onUserChanged);
  }

  final AuthService _auth;
  final FirestoreService _firestore;
  final LocalDbService _localDb;
  final SettingsService _settings;
  late final StreamSubscription<User?> _sub;

  AuthStatus status = AuthStatus.unknown;
  User? user;
  UserProfile? profile;
  bool busy = false;

  /// Set while registering, so the new profile is saved before pages load.
  bool _registering = false;

  String? get uid => user?.uid;

  Future<void> _onUserChanged(User? next) async {
    final previous = user?.uid;
    user = next;
    if (next == null) {
      profile = null;
      status = AuthStatus.signedOut;
      await _settings.setCachedProfile(null);
      if (previous != null) await _localDb.clearUser(previous);
      notifyListeners();
      return;
    }
    if (_registering) return;

    // Open straight away with the cached profile, then refresh from Firestore.
    final cached = _settings.cachedProfile;
    if (cached != null && cached['uid'] == next.uid) {
      profile = UserProfile.fromMap(next.uid, cached);
    }
    status = AuthStatus.signedIn;
    notifyListeners();
    await loadProfile();
  }

  Future<void> loadProfile() async {
    final current = user;
    if (current == null) return;
    try {
      final stored = await _firestore.getProfile(current.uid);
      await _setProfile(stored ??
          UserProfile(uid: current.uid, name: current.displayName ?? '', email: current.email ?? ''));
    } catch (e) {
      debugPrint('Profile load failed: $e');
      profile ??= UserProfile(uid: current.uid, name: current.displayName ?? '', email: current.email ?? '');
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
        _registering = true;
        try {
          final created = await _auth.register(name: name, email: email, password: password);
          final fresh = UserProfile(
            uid: created.uid,
            name: name.trim(),
            email: email.trim(),
            nim: nim.trim(),
            studyProgram: studyProgram.trim(),
          );
          await _firestore.saveProfile(fresh);
          await _setProfile(fresh);
          user = created;
          status = AuthStatus.signedIn;
        } finally {
          _registering = false;
        }
      });

  Future<void> login(String email, String password) =>
      _run(() => _auth.login(email: email, password: password));

  Future<void> resetPassword(String email) => _run(() => _auth.sendPasswordReset(email));

  Future<void> updateProfile(UserProfile updated) => _run(() async {
        await _firestore.saveProfile(updated);
        await _setProfile(updated);
      });

  /// The auth listener clears the profile and the local cache.
  Future<void> logout() => _auth.logout();

  Future<void> _setProfile(UserProfile next) async {
    profile = next;
    await _settings.setCachedProfile({'uid': next.uid, ...next.toMap()});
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

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}
