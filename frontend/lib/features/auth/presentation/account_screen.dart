import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/network/api_error.dart';
import '../application/auth_controller.dart';

/// S-34 Profil akun and S-35 Hapus akun (PRD F-12 AC5).
class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final password = TextEditingController();
    final confirm = TextEditingController();
    String? error;
    await showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Hapus akun?'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Akun, laporan, sanggahan, dan pendampingan Anda dihapus permanen dari server. '
                  'Riwayat pemeriksaan di HP ini tetap ada.',
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: password,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Kata sandi',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: confirm,
                  decoration: InputDecoration(
                    labelText: 'Ketik HAPUS',
                    errorText: error,
                    errorMaxLines: 3,
                    border: const OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: context.risk.danger.accent,
                foregroundColor: context.risk.danger.container,
                minimumSize: const Size(0, 48),
              ),
              onPressed: () async {
                if (confirm.text.trim() != 'HAPUS') {
                  setState(() => error = 'Ketik HAPUS untuk mengonfirmasi.');
                  return;
                }
                try {
                  await ref
                      .read(authProvider.notifier)
                      .deleteAccount(password.text);
                  if (context.mounted) Navigator.pop(context);
                } on ApiError catch (e) {
                  setState(() => error = e.field('password') ?? e.message);
                }
              },
              child: const Text('Hapus akun'),
            ),
          ],
        ),
      ),
    );
    password.dispose();
    confirm.dispose();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).value;
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Akun')),
      body: SafeArea(
        child: user == null
            ? Padding(
                padding: const EdgeInsets.all(20),
                child: FilledButton(
                  onPressed: () => context.push('/auth/login'),
                  child: const Text('Masuk'),
                ),
              )
            : ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Text(user.name, style: t.titleLarge),
                  Text(user.email, style: t.bodyMedium),
                  if (user.contactPhone != null)
                    Text(user.contactPhone!, style: t.bodyMedium),
                  const SizedBox(height: 24),
                  OutlinedButton(
                    onPressed: () async {
                      await ref.read(authProvider.notifier).logout();
                      if (context.mounted) context.pop();
                    },
                    child: const Text('Keluar'),
                  ),
                  const SizedBox(height: 32),
                  TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: context.risk.danger.accent,
                    ),
                    onPressed: () => _delete(context, ref),
                    child: const Text('Hapus akun'),
                  ),
                ],
              ),
      ),
    );
  }
}
