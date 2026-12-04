import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_error.dart';
import '../application/auth_controller.dart';
import '../../../core/ui/kit.dart';

/// S-32/S-33: request a reset code by e-mail, then set a new password (PRD F-12 AC4).
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _email = TextEditingController();
  final _code = TextEditingController();
  final _password = TextEditingController();
  bool _sent = false;
  bool _busy = false;
  ApiError? _error;

  @override
  void dispose() {
    for (final c in [_email, _code, _password]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } on ApiError catch (e) {
      setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final api = ref.read(authApiProvider);
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Lupa kata sandi')),
      body: SafeArea(
        child: ListView(
          padding: kPagePadding,
          children: [
            Text(
              'Masukkan email akun Anda. Kami kirim kode untuk membuat kata sandi baru.',
              style: t.bodyLarge,
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _email,
              enabled: !_sent,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                labelText: 'Email akun',
                errorText: _error?.field('email'),
              ),
            ),
            const SizedBox(height: kFieldGap),
            if (!_sent)
              FilledButton(
                onPressed: _busy
                    ? null
                    : () => _run(() async {
                        await api.forgot(_email.text.trim());
                        setState(() => _sent = true);
                      }),
                child: const Text('Kirim kode reset'),
              )
            else ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.mark_email_read_rounded,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Jika email terdaftar, kode reset sudah dikirim. Tidak ada email? Periksa folder Spam.',
                        style: t.bodyMedium,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: kFieldGap),
              TextField(
                controller: _code,
                decoration: InputDecoration(
                  labelText: 'Kode reset',
                  errorText: _error?.field('token'),
                ),
              ),
              const SizedBox(height: kFieldGap),
              TextField(
                controller: _password,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: 'Kata sandi baru',
                  helperText: 'Minimal 8 karakter, berisi huruf dan angka.',
                  errorText: _error?.field('password'),
                  errorMaxLines: 3,
                ),
              ),
              const SizedBox(height: kFieldGap),
              FilledButton(
                onPressed: _busy
                    ? null
                    : () => _run(() async {
                        await api.reset(
                          email: _email.text.trim(),
                          token: _code.text.trim(),
                          password: _password.text,
                        );
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Kata sandi diganti. Silakan masuk.'),
                          ),
                        );
                        context.pop();
                      }),
                child: const Text('Simpan kata sandi baru'),
              ),
            ],
            if (_error != null && _error!.fields.isEmpty) ...[
              const SizedBox(height: 12),
              Text(
                _error!.message,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
