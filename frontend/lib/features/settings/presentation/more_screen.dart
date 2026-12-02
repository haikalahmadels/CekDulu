import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/application/auth_controller.dart';
import '../../auth/presentation/login_gate.dart';

/// S-60 Lainnya.
class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).value;
    Future<void> signedIn(String route, String reason) async {
      if (await ensureSignedIn(context, ref, reason: reason) &&
          context.mounted) {
        context.push(route);
      }
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Lainnya')),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.account_circle_rounded),
            title: Text(user == null ? 'Masuk / Daftar' : user.name),
            subtitle: Text(
              user?.email ?? 'Diperlukan untuk melapor dan Mode Pendamping',
            ),
            onTap: () => user == null
                ? context.push('/auth/login')
                : context.push('/account'),
          ),
          ListTile(
            leading: const Icon(Icons.flag_rounded),
            title: const Text('Laporkan nomor penipu'),
            onTap: () => signedIn(
              '/report/new',
              'Untuk melapor, Anda perlu akun agar laporan tidak disalahgunakan.',
            ),
          ),
          ListTile(
            leading: const Icon(Icons.fact_check_rounded),
            title: const Text('Laporan & sanggahan saya'),
            onTap: () => signedIn(
              '/cases',
              'Masuk untuk melihat laporan dan sanggahan Anda.',
            ),
          ),
          ListTile(
            leading: const Icon(Icons.gavel_rounded),
            title: const Text('Ajukan sanggahan'),
            subtitle: const Text('Nomor Anda dilaporkan karena keliru'),
            onTap: () => signedIn(
              '/dispute/new',
              'Untuk mengajukan sanggahan, Anda perlu akun.',
            ),
          ),
          ListTile(
            leading: const Icon(Icons.menu_book_rounded),
            title: const Text('Pustaka modus penipuan'),
            onTap: () => context.push('/modus'),
          ),
          ListTile(
            leading: const Icon(Icons.settings_rounded),
            title: const Text('Pengaturan'),
            onTap: () => context.push('/settings'),
          ),
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: const Text('Cara kerja & privasi'),
            onTap: () => context.push('/settings/privacy'),
          ),
          ListTile(
            leading: const Icon(Icons.info_outline_rounded),
            title: const Text('Tentang & koneksi server'),
            onTap: () => context.push('/settings/about'),
          ),
        ],
      ),
    );
  }
}
