import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/application/auth_controller.dart';
import '../../auth/presentation/login_gate.dart';
import '../../../core/ui/kit.dart';

/// S-60 Lainnya.
class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).value;
    final scheme = Theme.of(context).colorScheme;
    Future<void> signedIn(String route, String reason) async {
      if (await ensureSignedIn(context, ref, reason: reason) &&
          context.mounted) {
        context.push(route);
      }
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Lainnya')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Card(
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 8,
              ),
              leading: CircleAvatar(
                radius: 24,
                backgroundColor: scheme.primaryContainer,
                foregroundColor: scheme.onPrimaryContainer,
                child: user == null
                    ? const Icon(Icons.person_rounded)
                    : Text(
                        _initials(user.name),
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
              ),
              title: Text(user == null ? 'Masuk / Daftar' : user.name),
              subtitle: Text(
                user?.email ?? 'Diperlukan untuk melapor dan Mode Pendamping',
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => user == null
                  ? context.push('/auth/login')
                  : context.push('/account'),
            ),
          ),
          const SectionTitle('Laporan'),
          MenuGroup([
            ListTile(
              leading: const IconTile(Icons.flag_rounded),
              title: const Text('Laporkan nomor penipu'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => signedIn(
                '/report/new',
                'Untuk melapor, Anda perlu akun agar laporan tidak disalahgunakan.',
              ),
            ),
            ListTile(
              leading: const IconTile(Icons.fact_check_rounded),
              title: const Text('Laporan & sanggahan saya'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => signedIn(
                '/cases',
                'Masuk untuk melihat laporan dan sanggahan Anda.',
              ),
            ),
            ListTile(
              leading: const IconTile(Icons.gavel_rounded),
              title: const Text('Ajukan sanggahan'),
              subtitle: const Text('Nomor Anda dilaporkan karena keliru'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => signedIn(
                '/dispute/new',
                'Untuk mengajukan sanggahan, Anda perlu akun.',
              ),
            ),
          ]),
          const SectionTitle('Belajar & pengaturan'),
          MenuGroup([
            ListTile(
              leading: const IconTile(Icons.menu_book_rounded),
              title: const Text('Pustaka modus penipuan'),
              subtitle: const Text('Kenali penipuan yang sering terjadi'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => context.push('/modus'),
            ),
            ListTile(
              leading: const IconTile(Icons.tune_rounded),
              title: const Text('Pengaturan'),
              subtitle: const Text('Ukuran teks, riwayat, statistik'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => context.push('/settings'),
            ),
            ListTile(
              leading: const IconTile(Icons.lock_rounded),
              title: const Text('Cara kerja & privasi'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => context.push('/settings/privacy'),
            ),
            ListTile(
              leading: const IconTile(Icons.info_outline_rounded),
              title: const Text('Tentang & koneksi server'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => context.push('/settings/about'),
            ),
          ]),
        ],
      ),
    );
  }
}

/// "Sri Wahyuni" -> "SW".
String _initials(String name) => name
    .trim()
    .split(RegExp(r'\s+'))
    .take(2)
    .map((w) => w.isEmpty ? '' : w[0].toUpperCase())
    .join();
