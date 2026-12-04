import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/network/api_error.dart';
import '../application/auth_controller.dart';
import '../../../core/ui/kit.dart';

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
                  decoration: const InputDecoration(labelText: 'Kata sandi'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: confirm,
                  decoration: InputDecoration(
                    labelText: 'Ketik HAPUS',
                    errorText: error,
                    errorMaxLines: 3,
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
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          InitialsAvatar(user.name, radius: 32),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  user.name,
                                  style: t.titleLarge!.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(user.email, style: t.bodyMedium),
                                if (user.contactPhone != null)
                                  Text(user.contactPhone!, style: t.bodyMedium),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  MenuGroup([
                    ListTile(
                      leading: const IconTile(Icons.fact_check_rounded),
                      title: const Text('Laporan & sanggahan saya'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => context.push('/cases'),
                    ),
                    ListTile(
                      leading: const IconTile(Icons.logout_rounded),
                      title: const Text('Keluar'),
                      onTap: () async {
                        await ref.read(authProvider.notifier).logout();
                        if (context.mounted) context.pop();
                      },
                    ),
                  ]),
                  const SizedBox(height: 16),
                  // Destructive action kept apart from the rest (DESIGN §7 ConfirmDialog).
                  MenuGroup([
                    ListTile(
                      leading: IconTile(
                        Icons.delete_outline_rounded,
                        tint: context.risk.danger.container,
                        color: context.risk.danger.accent,
                      ),
                      title: Text(
                        'Hapus akun',
                        style: TextStyle(color: context.risk.danger.accent),
                      ),
                      subtitle: const Text(
                        'Menghapus akun dan laporan yang belum ditinjau',
                      ),
                      onTap: () => _delete(context, ref),
                    ),
                  ]),
                ],
              ),
      ),
    );
  }
}
