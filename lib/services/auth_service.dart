import '../models/user_profile.dart';
import 'api_client.dart';
import 'token_storage.dart';

/// Registration, login and logout against the Laravel API (Sanctum tokens).
class AuthService {
  AuthService(this._api, this._tokens);

  final ApiClient _api;
  final TokenStorage _tokens;

  Future<bool> hasSession() async => (await _tokens.read()) != null;

  Future<UserProfile> register({
    required String name,
    required String nim,
    required String studyProgram,
    required String email,
    required String password,
  }) async {
    final body = await _api.post('/api/auth/register', {
      'name': name.trim(),
      'nim': nim.trim(),
      'study_program': studyProgram.trim(),
      'email': email.trim(),
      'password': password,
    }) as Map<String, dynamic>;
    return _startSession(body);
  }

  Future<UserProfile> login({required String email, required String password}) async {
    final body = await _api.post('/api/auth/login', {
      'email': email.trim(),
      'password': password,
    }) as Map<String, dynamic>;
    return _startSession(body);
  }

  Future<UserProfile> me() async {
    final body = await _api.get('/api/auth/me') as Map<String, dynamic>;
    return UserProfile.fromJson(body['user'] as Map<String, dynamic>);
  }

  Future<UserProfile> updateProfile(UserProfile profile) async {
    final body = await _api.put('/api/auth/profile', profile.toJson()) as Map<String, dynamic>;
    return UserProfile.fromJson(body['user'] as Map<String, dynamic>);
  }

  /// Revokes the token on the server when possible, then forgets it locally.
  Future<void> logout() async {
    try {
      await _api.post('/api/auth/logout');
    } on ApiException {
      // Still sign out locally when offline or the token is already gone.
    } finally {
      await _tokens.clear();
    }
  }

  Future<void> clearLocalSession() => _tokens.clear();

  Future<UserProfile> _startSession(Map<String, dynamic> body) async {
    await _tokens.save(body['token'] as String);
    return UserProfile.fromJson(body['user'] as Map<String, dynamic>);
  }
}
