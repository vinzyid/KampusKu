/// All external endpoints and keys in one place (see README, "Konfigurasi API").
///
/// The holiday API is public and needs no key. The assistant key
/// (GITHUB_MODELS_TOKEN) lives only on the Laravel server, never in the app.
class ApiConfig {
  ApiConfig._();

  /// Public REST API for Indonesian national holidays (HTTPS, no key).
  static const holidayApiUrl = 'https://dayoffapi.vercel.app/api';

  /// Laravel backend. 10.0.2.2 is the host machine as seen from the Android
  /// emulator. On a real phone, change it in Pengaturan > Alamat server.
  static const defaultBackendUrl = 'http://10.0.2.2:8000';

  static const requestTimeout = Duration(seconds: 15);
  static const assistantTimeout = Duration(seconds: 90);
}
