import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/utils/validators.dart';
import '../../providers/auth_provider.dart';
import '../../providers/settings_provider.dart';
import '../../services/auth_service.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/loading_button.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _nim = TextEditingController();
  final _program = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void dispose() {
    for (final c in [_name, _nim, _program, _email, _password, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    try {
      await context.read<AuthProvider>().register(
            name: _name.text,
            nim: _nim.text,
            studyProgram: _program.text,
            email: _email.text,
            password: _password.text,
          );
      if (!mounted) return;
      await context.read<SettingsProvider>().rememberEmail(_email.text.trim());
      if (!mounted) return;
      // AuthGate at the root now shows the app.
      Navigator.of(context).popUntil((route) => route.isFirst);
    } on AuthFailure catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final busy = context.watch<AuthProvider>().busy;
    const gap = SizedBox(height: Gap.lg);

    return Scaffold(
      appBar: AppBar(title: const Text('Daftar akun')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(Gap.xxl, Gap.sm, Gap.xxl, Gap.xxl),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Isi data mahasiswa. NIM dan prodi dipakai di profil.', style: text.bodyMedium),
                const SizedBox(height: Gap.xxl),
                AppTextField(
                  label: 'Nama lengkap',
                  controller: _name,
                  autofillHints: const [AutofillHints.name],
                  validator: (v) => Validators.required(v, field: 'Nama'),
                ),
                gap,
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: AppTextField(
                        label: 'NIM',
                        controller: _nim,
                        keyboardType: TextInputType.number,
                        validator: Validators.nim,
                      ),
                    ),
                    const SizedBox(width: Gap.md),
                    Expanded(
                      child: AppTextField(
                        label: 'Program studi',
                        controller: _program,
                        hint: 'Teknologi Informasi',
                        validator: (v) => Validators.required(v, field: 'Prodi'),
                      ),
                    ),
                  ],
                ),
                gap,
                AppTextField(
                  label: 'Email',
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  validator: Validators.email,
                ),
                gap,
                AppTextField(
                  label: 'Kata sandi',
                  controller: _password,
                  obscureText: true,
                  autofillHints: const [AutofillHints.newPassword],
                  validator: Validators.password,
                ),
                gap,
                AppTextField(
                  label: 'Ulangi kata sandi',
                  controller: _confirm,
                  obscureText: true,
                  textInputAction: TextInputAction.done,
                  validator: (v) => v != _password.text ? 'Kata sandi tidak sama' : null,
                  onSubmitted: (_) => _submit(),
                ),
                const SizedBox(height: Gap.xxl),
                LoadingButton(label: 'Buat akun', loading: busy, onPressed: _submit),
                const SizedBox(height: Gap.md),
                TextButton(
                  onPressed: busy ? null : () => Navigator.pop(context),
                  child: const Text('Sudah punya akun? Masuk'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
