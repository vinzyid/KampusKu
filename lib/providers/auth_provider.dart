import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/user_profile.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../services/local_db_service.dart';

enum AuthStatus { unknown, signedOut, signedIn }

/// Signed-in user and profile, shared by every page.
class AuthProvider extends ChangeNotifier {
  AuthProvider(this._auth, this._firestore, this._localDb) {
    _sub = _auth.authChanges().listen(_onUserChanged);
  }

  final AuthService _auth;
  final FirestoreService _firestore;
  final LocalDbService _localDb;
  late final StreamSubscription<User?> _sub;

  AuthStatus status = AuthStatus.unknown;
  User? user;
  UserProfile? profile;
  bool busy = false;

  String? get uid => user?.uid;

  Future<void> _onUserChanged(User? next) async {
    user = next;
    if (next == null) {
      profile = null;
      status = AuthStatus.signedOut;
      notifyListeners();
      return;
    }
    status = AuthStatus.signedIn;
    notifyListeners();
    await loadProfile();
  }

  Future<void> loadProfile() async {
    final current = user;
    if (current == null) return;
    try {
      profile = await _firestore.getProfile(current.uid) ??
          UserProfile(
            uid: current.uid,
            name: current.displayName ?? '',
            email: current.email ?? '',
          );
    } catch (e) {
      debugPrint('Profile load failed: $e');
      profile ??= UserProfile(
        uid: current.uid,
        name: current.displayName ?? '',
        email: current.email ?? '',
      );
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
        final created = await _auth.register(
          name: name,
          email: email,
          password: password,
        );
        final newProfile = UserProfile(
          uid: created.uid,
          name: name.trim(),
          email: email.trim(),
          nim: nim.trim(),
          studyProgram: studyProgram.trim(),
        );
        await _firestore.saveProfile(newProfile);
        profile = newProfile;
      });

  Future<void> login(String email, String password) =>
      _run(() => _auth.login(email: email, password: password));

  Future<void> resetPassword(String email) =>
      _run(() => _auth.sendPasswordReset(email));

  Future<void> updateProfile(UserProfile updated) => _run(() async {
        await _firestore.saveProfile(updated);
        profile = updated;
      });

  Future<void> logout() async {
    final id = uid;
    await _auth.logout();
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

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}
