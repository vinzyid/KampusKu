/// Form validators shared by the login, register, and form pages.
class Validators {
  Validators._();

  static final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String? required(String? value, {String field = 'Kolom ini'}) {
    if (value == null || value.trim().isEmpty) return '$field wajib diisi';
    return null;
  }

  static String? email(String? value) {
    final empty = required(value, field: 'Email');
    if (empty != null) return empty;
    if (!_email.hasMatch(value!.trim())) return 'Format email belum benar';
    return null;
  }

  static String? password(String? value) {
    final empty = required(value, field: 'Kata sandi');
    if (empty != null) return empty;
    if (value!.length < 6) return 'Minimal 6 karakter';
    return null;
  }

  static String? nim(String? value) {
    final empty = required(value, field: 'NIM');
    if (empty != null) return empty;
    if (!RegExp(r'^\d{6,15}$').hasMatch(value!.trim())) {
      return 'NIM berisi 6 sampai 15 angka';
    }
    return null;
  }
}
