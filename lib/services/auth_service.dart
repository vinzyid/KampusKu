import 'package:firebase_auth/firebase_auth.dart';

/// Wraps Firebase Authentication and turns its error codes into messages
/// a student can act on.
class AuthService {
  AuthService({FirebaseAuth? auth}) : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  Stream<User?> authChanges() => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  Future<User> register({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      await cred.user!.updateDisplayName(name.trim());
      return cred.user!;
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_message(e.code));
    }
  }

  Future<User> login({required String email, required String password}) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return cred.user!;
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_message(e.code));
    }
  }

  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_message(e.code));
    }
  }

  Future<void> logout() => _auth.signOut();

  /// Fresh ID token for calls to the Laravel backend.
  Future<String?> idToken() async => _auth.currentUser?.getIdToken();

  String _message(String code) => switch (code) {
        'email-already-in-use' => 'Email ini sudah terdaftar. Coba masuk.',
        'invalid-email' => 'Format email belum benar',
        'weak-password' => 'Kata sandi terlalu lemah, minimal 6 karakter',
        'user-not-found' ||
        'wrong-password' ||
        'invalid-credential' =>
          'Email atau kata sandi salah',
        'user-disabled' => 'Akun ini dinonaktifkan',
        'too-many-requests' => 'Terlalu banyak percobaan. Tunggu sebentar.',
        'network-request-failed' => 'Tidak ada koneksi internet',
        _ => 'Gagal memproses akun ($code)',
      };
}

class AuthFailure implements Exception {
  const AuthFailure(this.message);
  final String message;

  @override
  String toString() => message;
}
