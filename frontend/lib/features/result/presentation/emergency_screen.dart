import 'package:flutter/material.dart';

/// S-18 "Saya sudah telanjur…" (PRD F-09 AC8). Static, works offline.
class EmergencyScreen extends StatelessWidget {
  const EmergencyScreen({super.key, this.initialCase = 0});

  /// Which case opens first: 0 APK, 1 link, 2 transfer, 3 OTP.
  final int initialCase;

  static const _cases = [
    (
      'Sudah menginstal file aplikasi (APK)',
      [
        'Matikan data seluler dan Wi-Fi, atau nyalakan mode pesawat.',
        'Hapus aplikasi tersebut. Jika tidak bisa dihapus, buka Setelan → Keamanan → Aplikasi admin perangkat, matikan aksesnya, lalu hapus.',
        'Hubungi bank Anda lewat nomor resmi di kartu ATM atau situs resminya, minta blokir m-banking sementara.',
        'Ganti PIN m-banking dan kata sandi e-mail dari HP lain.',
        'Simpan bukti (screenshot chat dan nama file), lalu laporkan.',
      ],
    ),
    (
      'Sudah mengisi data di link',
      [
        'Jangan isi apa pun lagi di halaman tersebut.',
        'Segera ganti kata sandi akun yang datanya Anda isi.',
        'Jika itu data bank atau kartu, hubungi bank Anda lewat nomor resmi.',
      ],
    ),
    (
      'Sudah mentransfer uang',
      [
        'Segera hubungi bank Anda lewat nomor resmi dan minta rekening tujuan diblokir.',
        'Simpan bukti transfer dan percakapan.',
        'Laporkan rekening tujuan di cekrekening.id.',
      ],
    ),
    (
      'Sudah memberikan kode OTP',
      [
        'Hubungi bank atau penyedia layanan lewat nomor resmi, minta akun diblokir sementara.',
        'Ganti kata sandi dan PIN akun tersebut.',
        'Periksa riwayat transaksi dan perangkat yang masuk ke akun Anda.',
      ],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Saya sudah telanjur…')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            Text(
              'Tetap tenang. Lakukan langkah ini secepatnya.',
              style: t.bodyLarge,
            ),
            for (final (i, (title, steps)) in _cases.indexed)
              Card(
                margin: const EdgeInsets.only(top: 16),
                clipBehavior: Clip.antiAlias,
                child: ExpansionTile(
                  initiallyExpanded: i == initialCase,
                  title: Text(title, style: t.titleMedium),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  expandedCrossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final (n, s) in steps.indexed)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text('${n + 1}. $s', style: t.bodyMedium),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
