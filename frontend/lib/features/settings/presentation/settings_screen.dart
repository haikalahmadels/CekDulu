import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_theme.dart';
import '../../history/data/history_repository.dart';
import '../application/settings_controller.dart';
import '../../../core/ui/kit.dart';

/// S-61 Pengaturan (PRD F-17).
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  static final _scales = {1.0: 'Normal', 1.15: 'Besar', 1.3: 'Sangat besar'};
  static const _retention = {
    30: '30 hari',
    90: '90 hari',
    365: '1 tahun',
    0: 'Selamanya',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider).value;
    final c = ref.read(settingsProvider.notifier);
    final t = Theme.of(context).textTheme;
    if (s == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        padding: kPagePadding,
        children: [
          const SectionTitle('Ukuran teks', top: 0),
          SegmentedButton<double>(
            showSelectedIcon: false, // same as every other segmented row
            segments: [
              for (final e in _scales.entries)
                ButtonSegment(value: e.key, label: Text(e.value)),
            ],
            selected: {
              _scales.keys.firstWhere(
                (k) => (k - s.textScale).abs() < 0.01,
                orElse: () => 1.0,
              ),
            },
            onSelectionChanged: (v) => c.setTextScale(v.first),
          ),
          const SizedBox(height: 10),
          // Live sample so the choice is visible before leaving the screen.
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              'Contoh: Jangan instal. File ini bisa mencuri kode OTP.',
              style: t.bodyLarge,
            ),
          ),
          const SectionTitle('Simpan riwayat selama'),
          DropdownButtonFormField<int>(
            initialValue: _retention.containsKey(s.retentionDays)
                ? s.retentionDays
                : 90,
            isExpanded:
                true, // long labels ellipsize instead of overflowing at 2x text
            decoration: const InputDecoration(),
            items: [
              for (final e in _retention.entries)
                DropdownMenuItem(value: e.key, child: Text(e.value)),
            ],
            onChanged: (v) => c.setRetention(v!),
          ),
          // Field gap: at 8 the delete button read as part of the dropdown.
          const SizedBox(height: kFieldGap),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: context.risk.danger.accent,
            ),
            onPressed: () async {
              final yes = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Hapus semua riwayat?'),
                  content: const Text(
                    'Semua hasil pemeriksaan di HP ini dihapus.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Batal'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('Hapus semua'),
                    ),
                  ],
                ),
              );
              if (yes != true) return;
              await ref.read(historyRepositoryProvider).clear();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Riwayat dihapus.')),
                );
              }
            },
            child: const Text('Hapus riwayat'),
          ),
          const SectionTitle('Data & koneksi'),
          MenuGroup([
            SwitchListTile(
              title: const Text('Mode offline penuh'),
              subtitle: const Text(
                'Tidak menghubungi server sama sekali. Link dan nomor tidak bisa dicek; file dan pesan tetap diperiksa di HP.',
              ),
              value: s.offlineOnly,
              onChanged: c.setOfflineOnly,
            ),
            SwitchListTile(
              title: const Text('Kirim statistik anonim'),
              subtitle: const Text(
                'Hanya jenis pemeriksaan, tingkat risiko, dan kode modus per hari. Tanpa isi pesan, nomor, link, atau identitas HP. Dipakai untuk dasbor admin.',
              ),
              value: s.shareStats,
              onChanged: c.setShareStats,
            ),
          ], indent: 16),
          const SizedBox(height: 16),
          MenuGroup([
            ListTile(
              leading: const IconTile(Icons.lock_rounded),
              title: const Text('Cara kerja & kebijakan privasi'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => context.push('/settings/privacy'),
            ),
          ]),
        ],
      ),
    );
  }
}

/// S-62 in plain words (PRD §9, F-17 AC3).
class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  static const _sections = [
    (
      Icons.phone_android_rounded,
      'Diperiksa di HP Anda',
      'File APK dan screenshot diperiksa di HP ini dan dihapus setelah selesai. Keduanya tidak pernah dikirim ke server.',
    ),
    (
      Icons.lock_rounded,
      'Yang dikirim ke server',
      'Hanya link, nomor yang ingin dicek, dan sidik jari (SHA-256) file APK. Server tidak menyimpan riwayat pemeriksaan Anda.',
    ),
    (
      Icons.history_rounded,
      'Riwayat',
      'Hasil pemeriksaan disimpan di HP ini saja dan dihapus otomatis sesuai pengaturan (bawaan 90 hari). Anda bisa menghapusnya kapan saja.',
    ),
    (
      Icons.flag_rounded,
      'Laporan',
      'Laporan memerlukan akun agar tidak disalahgunakan. Nomor yang dilaporkan disimpan terenkripsi dan hanya ditampilkan tersamar. Bukti foto hanya disimpan bila Anda setuju, dan dihapus 90 hari setelah ditinjau.',
    ),
    (
      Icons.info_outline_rounded,
      'Hasil bukan vonis',
      'Hasil adalah indikasi dari pemeriksaan otomatis. "Belum ada laporan" tidak berarti pasti aman.',
    ),
    (
      Icons.verified_user_rounded,
      'Hak Anda',
      'Anda bisa menghapus riwayat, menghapus akun beserta semua laporannya, dan mengajukan sanggahan bila nomor Anda dilaporkan keliru. Mengikuti semangat UU No. 27 Tahun 2022 tentang Pelindungan Data Pribadi.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Cara kerja & privasi')),
      body: ListView(
        padding: kPagePadding,
        children: [
          Text(
            'CekDulu memeriksa sebanyak mungkin di HP Anda sendiri.',
            style: t.bodyLarge,
          ),
          const SizedBox(height: 16),
          for (final (icon, title, body) in _sections)
            Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        IconTile(icon),
                        const SizedBox(width: 12),
                        Expanded(child: Text(title, style: t.titleMedium)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(body, style: t.bodyMedium),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
