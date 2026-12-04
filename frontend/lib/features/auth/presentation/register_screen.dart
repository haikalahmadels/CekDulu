import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_error.dart';
import '../application/auth_controller.dart';
import '../../../core/ui/kit.dart';

/// S-31 Daftar. Pops `true` when the account is created and signed in.
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  ApiError? _error;

  @override
  void dispose() {
    for (final c in [_name, _email, _phone, _password]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(authProvider.notifier)
          .register(
            name: _name.text,
            email: _email.text,
            password: _password.text,
            contactPhone: _phone.text.trim(),
          );
      if (mounted) context.pop(true);
    } on ApiError catch (e) {
      setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  InputDecoration _field(String label, String key, {String? helper}) =>
      InputDecoration(
        labelText: label,
        helperText: helper,
        helperMaxLines: 2,
        errorText: _error?.field(key),
        errorMaxLines: 3,
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Daftar')),
      body: SafeArea(
        child: ListView(
          padding: kPagePadding,
          children: [
            Text(
              'Akun dipakai untuk melapor dan Mode Pendamping. Nama dan nomor Anda tidak ditampilkan ke publik.',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 20),
            TextField(controller: _name, decoration: _field('Nama', 'name')),
            const SizedBox(height: kFieldGap),
            TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: _field('Email', 'email'),
            ),
            const SizedBox(height: kFieldGap),
            TextField(
              controller: _password,
              obscureText: true,
              decoration: _field(
                'Kata sandi',
                'password',
                helper: 'Minimal 8 karakter, berisi huruf dan angka.',
              ),
            ),
            const SizedBox(height: kFieldGap),
            TextField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: _field(
                'Nomor HP (opsional)',
                'contact_phone',
                helper: 'Hanya ditampilkan ke pendamping Anda, untuk menelepon Anda.',
              ),
            ),
            if (_error != null && _error!.fields.isEmpty) ...[
              const SizedBox(height: 12),
              Text(
                _error!.message,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _busy ? null : _submit,
              child: Text(_busy ? 'Memproses…' : 'Daftar'),
            ),
          ],
        ),
      ),
    );
  }
}
