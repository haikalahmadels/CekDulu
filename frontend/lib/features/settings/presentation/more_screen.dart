import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/application/auth_controller.dart';
import '../../auth/presentation/login_gate.dart';
import '../../../core/ui/kit.dart';
import '../application/settings_controller.dart';

/// S-60 Lainnya.
class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).value;
    final theme =
        ref.watch(settingsProvider).value?.themeMode ?? ThemeMode.system;
    Future<void> signedIn(String route, String reason) async {
      if (await ensureSignedIn(context, ref, reason: reason) &&
          context.mounted) {
        context.push(route);
      }
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Lainnya')),
      body: ListView(
        padding: kPagePadding,
        children: [
          Card(
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 8,
              ),
              leading: InitialsAvatar(user?.name),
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
              leading: const IconTile(Icons.contrast_rounded),
              title: const Text('Tema'),
              subtitle: Text(themeLabels[theme]!),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => showThemeSheet(context, ref),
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

const themeLabels = {
  ThemeMode.system: 'Ikuti pengaturan HP',
  ThemeMode.light: 'Terang',
  ThemeMode.dark: 'Gelap',
};

/// Light / dark / follow the phone, applied at once and kept on this phone.
Future<void> showThemeSheet(BuildContext context, WidgetRef ref) async {
  final current =
      ref.read(settingsProvider).value?.themeMode ?? ThemeMode.system;
  final picked = await showOptionSheet<ThemeMode>(
    context,
    title: 'Tema',
    current: current,
    options: [
      (
        ThemeMode.light,
        themeLabels[ThemeMode.light]!,
        Icons.light_mode_rounded,
      ),
      (ThemeMode.dark, themeLabels[ThemeMode.dark]!, Icons.dark_mode_rounded),
      (
        ThemeMode.system,
        themeLabels[ThemeMode.system]!,
        Icons.phone_android_rounded,
      ),
    ],
  );
  if (picked != null) {
    await ref.read(settingsProvider.notifier).setThemeMode(picked.$1);
  }
}
