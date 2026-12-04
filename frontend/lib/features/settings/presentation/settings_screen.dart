import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_theme.dart';
import '../../history/data/history_repository.dart';
import '../application/settings_controller.dart';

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
        padding: const EdgeInsets.all(16),
        children: [
          Text('Ukuran teks', style: t.titleMedium),
          const SizedBox(height: 8),
          SegmentedButton<double>(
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
          const SizedBox(height: 24),
          Text('Simpan riwayat selama', style: t.titleMedium),
          const SizedBox(height: 8),
          DropdownButtonFormField<int>(
            initialValue: _retention.containsKey(s.retentionDays)
                ? s.retentionDays
                : 90,
            isExpanded:
                true, // long labels ellipsize instead of overflowing at 2x text
            decoration: const InputDecoration(border: OutlineInputBorder()),
            items: [
              for (final e in _retention.entries)
                DropdownMenuItem(value: e.key, child: Text(e.value)),
            ],
            onChanged: (v) => c.setRetention(v!),
          ),
          const SizedBox(height: 8),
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
          const SizedBox(height: 16),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Mode offline penuh'),
            subtitle: const Text(
              'Tidak menghubungi server sama sekali. Link dan nomor tidak bisa dicek; file dan pesan tetap diperiksa di HP.',
            ),
            value: s.offlineOnly,
            onChanged: c.setOfflineOnly,
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Kirim statistik anonim'),
            subtitle: const Text(
              'Hanya jenis pemeriksaan, tingkat risiko, dan kode modus per hari. Tanpa isi pesan, nomor, link, atau identitas HP. Dipakai untuk dasbor admin.',
            ),
            value: s.shareStats,
            onChanged: c.setShareStats,
          ),
          const Divider(height: 32),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.privacy_tip_outlined),
            title: const Text('Cara kerja & kebijakan privasi'),
            onTap: () => context.push('/settings/privacy'),
          ),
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
      'Diperiksa di HP Anda',
      'File APK dan screenshot diperiksa di HP ini dan dihapus setelah selesai. Keduanya tidak pernah dikirim ke server.',
    ),
    (
      'Yang dikirim ke server',
      'Hanya link, nomor yang ingin dicek, dan sidik jari (SHA-256) file APK. Server tidak menyimpan riwayat pemeriksaan Anda.',
    ),
    (
      'Riwayat',
      'Hasil pemeriksaan disimpan di HP ini saja dan dihapus otomatis sesuai pengaturan (bawaan 90 hari). Anda bisa menghapusnya kapan saja.',
    ),
    (
      'Laporan',
      'Laporan memerlukan akun agar tidak disalahgunakan. Nomor yang dilaporkan disimpan terenkripsi dan hanya ditampilkan tersamar. Bukti foto hanya disimpan bila Anda setuju, dan dihapus 90 hari setelah ditinjau.',
    ),
    (
      'Hasil bukan vonis',
      'Hasil adalah indikasi dari pemeriksaan otomatis. "Belum ada laporan" tidak berarti pasti aman.',
    ),
    (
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
        padding: const EdgeInsets.all(20),
        children: [
          for (final (title, body) in _sections) ...[
            Text(title, style: t.titleMedium),
            const SizedBox(height: 4),
            Text(body, style: t.bodyMedium),
            const SizedBox(height: 20),
          ],
        ],
      ),
    );
  }
}
