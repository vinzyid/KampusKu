import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/utils/validators.dart';
import '../../providers/auth_provider.dart';
import '../../providers/settings_provider.dart';
import '../../routes.dart';
import '../../services/api_client.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/brand_mark.dart';
import '../../widgets/loading_button.dart';
import '../settings/settings_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _email;
  final _password = TextEditingController();
  bool _hidePassword = true;

  @override
  void initState() {
    super.initState();
    _email = TextEditingController(text: context.read<SettingsProvider>().lastEmail ?? '');
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    try {
      await context.read<AuthProvider>().login(_email.text, _password.text);
      if (!mounted) return;
      await context.read<SettingsProvider>().rememberEmail(_email.text.trim());
    } on ApiException catch (e) {
      _show(e.message);
    }
  }

  void _show(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final busy = context.watch<AuthProvider>().busy;
    final width = MediaQuery.sizeOf(context).width;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Gap.xxl),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: width > 600 ? 420 : double.infinity),
              child: Form(
                key: _formKey,
                child: AutofillGroup(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Align(alignment: Alignment.centerLeft, child: BrandMark()),
                      const SizedBox(height: Gap.section),
                      Text('Masuk', style: text.headlineSmall),
                      const SizedBox(height: Gap.xs),
                      Text('Jadwal kuliah dan tugasmu tersimpan di server KampusKu.', style: text.bodyMedium),
                      const SizedBox(height: Gap.xxl),
                      AppTextField(
                        label: 'Email',
                        controller: _email,
                        hint: 'nama@kampus.ac.id',
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.email],
                        validator: Validators.email,
                      ),
                      const SizedBox(height: Gap.lg),
                      AppTextField(
                        label: 'Kata sandi',
                        controller: _password,
                        obscureText: _hidePassword,
                        textInputAction: TextInputAction.done,
                        autofillHints: const [AutofillHints.password],
                        validator: Validators.password,
                        onSubmitted: (_) => _submit(),
                        suffix: IconButton(
                          tooltip: _hidePassword ? 'Tampilkan' : 'Sembunyikan',
                          icon: Icon(_hidePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 20),
                          onPressed: () => setState(() => _hidePassword = !_hidePassword),
                        ),
                      ),
                      const SizedBox(height: Gap.xxl),
                      LoadingButton(label: 'Masuk', loading: busy, onPressed: _submit),
                      const SizedBox(height: Gap.lg),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text('Belum punya akun?', style: text.bodyMedium),
                          TextButton(
                            onPressed: busy ? null : () => Navigator.pushNamed(context, AppRoutes.register),
                            child: const Text('Daftar'),
                          ),
                        ],
                      ),
                      const SizedBox(height: Gap.xl),
                      Center(
                        child: TextButton.icon(
                          onPressed: () => showServerDialog(context),
                          icon: const Icon(Icons.dns_outlined, size: 18),
                          label: Text('Server: ${context.watch<SettingsProvider>().backendUrl}'),
                          style: TextButton.styleFrom(foregroundColor: Theme.of(context).textTheme.bodySmall?.color),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
