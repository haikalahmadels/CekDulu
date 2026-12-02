import '../../../domain/entities/identifier.dart';
import '../../../domain/entities/rules_pack.dart';
import '../../../domain/entities/verdict.dart';

/// Decision sentence per level (DESIGN §9.3), from the strongest finding.
String decisionSentence(EntityVerdict v) {
  final top = v.signals.isEmpty ? '' : ' ${v.signals.first.explanation}';
  final (stop, careful) = switch (v.entity.type) {
    EntityType.apk => ('Jangan instal.', 'Hati-hati, jangan instal dulu.'),
    EntityType.url => (
      'Jangan buka link ini.',
      'Hati-hati sebelum membuka link ini.',
    ),
    EntityType.phone || EntityType.bankAccount || EntityType.ewallet => (
      'Jangan transfer atau membalas nomor ini.',
      'Hati-hati sebelum transfer ke nomor ini.',
    ),
    EntityType.lenderName => (
      'Jangan meminjam dari sini.',
      'Hati-hati dengan pinjaman ini.',
    ),
    _ => ('Jangan ikuti pesan ini.', 'Hati-hati dengan pesan ini.'),
  };
  return switch (v.level) {
    RiskLevel.danger => '$stop$top',
    RiskLevel.caution => '$careful$top',
    RiskLevel.safe
        when _isNumber(v.entity.type) && v.failedSources.isNotEmpty =>
      'Pemeriksaan nomor butuh internet. Sambungkan internet, atau cek langsung di situs resmi di bawah.',
    RiskLevel.safe when _isNumber(v.entity.type) =>
      'Nomor ini belum pernah dilaporkan di CekDulu. Tetap berhati-hati.',
    RiskLevel.safe when v.entity.type == EntityType.lenderName =>
      'Nama ini terdaftar di OJK. Tetap baca bunga dan biayanya dengan teliti.',
    RiskLevel.safe when v.confidence == Confidence.low => 'Belum ditemukan tanda bahaya, tetapi pemeriksaannya belum lengkap. Tetap berhati-hati.',
    RiskLevel.safe =>
      'Belum ditemukan tanda bahaya. Tetap pastikan pengirimnya Anda kenal.',
  };
}

/// "Yang perlu Anda lakukan" (DESIGN §4.1).
List<String> nextSteps(EntityType type, RiskLevel level) =>
    switch ((type, level)) {
      (EntityType.apk, RiskLevel.danger) => const [
        'Jangan buka atau instal file ini.',
        'Hapus pesan dan file ini.',
        'Blokir dan laporkan pengirimnya.',
      ],
      (EntityType.apk, RiskLevel.caution) => const [
        'Jangan instal dulu.',
        'Tanyakan langsung ke pengirim lewat telepon, atau ke orang yang Anda percaya.',
        'Kalau masih ragu, hapus saja file ini.',
      ],
      (EntityType.apk, RiskLevel.safe) => const [
        'Pastikan Anda kenal pengirimnya.',
        'Sebisa mungkin, pasang aplikasi hanya dari Play Store.',
      ],
      (
        EntityType.phone || EntityType.bankAccount || EntityType.ewallet,
        RiskLevel.safe,
      ) =>
        const [
          'Sebelum transfer, pastikan nama pemilik sesuai di m-banking.',
          'Bila bisa, pakai rekening bersama atau fitur bayar di marketplace.',
        ],
      (EntityType.phone || EntityType.bankAccount || EntityType.ewallet, _) =>
        const [
          'Jangan transfer ke nomor ini.',
          'Kalau sudah telanjur transfer, segera hubungi bank Anda lewat nomor resmi.',
          'Laporkan nomor ini agar orang lain terlindungi.',
        ],
      (EntityType.lenderName, RiskLevel.safe) => const [
        'Baca bunga, biaya, dan tenor dengan teliti sebelum meminjam.',
        'Jangan beri akses kontak dan galeri yang tidak perlu.',
      ],
      (EntityType.lenderName, _) => const [
        'Jangan unduh aplikasinya atau mengajukan pinjaman.',
        'Cek nama resmi pinjol di situs OJK sebelum meminjam.',
        'Jangan kirim foto KTP atau data pribadi.',
      ],
      (_, RiskLevel.danger) => const [
        'Jangan klik link atau membalas pesan ini.',
        'Jangan berikan kode OTP, PIN, atau data pribadi.',
        'Hapus pesan, lalu blokir dan laporkan pengirimnya.',
      ],
      (_, RiskLevel.caution) => const [
        'Jangan klik link-nya dulu.',
        'Pastikan langsung ke pihak resmi lewat aplikasi atau nomor resminya.',
        'Kalau ragu, abaikan pesan ini.',
      ],
      (_, RiskLevel.safe) => const [
        'Tetap jangan berikan kode OTP kepada siapa pun.',
        'Pastikan pengirimnya Anda kenal.',
      ],
    };

String entityTypeLabel(EntityType t) => switch (t) {
  EntityType.apk => 'File aplikasi',
  EntityType.url => 'Link',
  EntityType.text => 'Isi pesan',
  EntityType.phone => 'Nomor HP',
  EntityType.bankAccount => 'Nomor rekening',
  EntityType.ewallet => 'E-wallet',
  EntityType.lenderName => 'Nama pinjol',
};

bool _isNumber(EntityType t) =>
    t == EntityType.phone ||
    t == EntityType.bankAccount ||
    t == EntityType.ewallet;

/// Short subject for cards: long messages become a quoted excerpt, numbers
/// are masked (PRD F-05 AC6).
String subjectOf(Entity e) {
  if (_isNumber(e.type)) {
    final masked = IdentifierNormalizer.mask(e.type, e.value);
    final where = e.details['Bank / e-wallet'];
    return where == null ? masked : '$where · $masked';
  }
  if (e.type != EntityType.text) return e.value;
  final flat = e.value.replaceAll(RegExp(r'\s+'), ' ').trim();
  return '"${flat.length > 80 ? '${flat.substring(0, 80)}…' : flat}"';
}

/// "1 link · 1 nomor rekening" for a message with several parts.
String partsSummary(List<EntityVerdict> parts) {
  final counts = <String, int>{};
  for (final p in parts.where((p) => p.entity.type != EntityType.text)) {
    final label = entityTypeLabel(p.entity.type).toLowerCase();
    counts[label] = (counts[label] ?? 0) + 1;
  }
  return 'Pesan berisi ${counts.entries.map((e) => '${e.value} ${e.key}').join(' · ')}';
}

/// The number as people type it, for pasting into official checker sites.
String plainNumber(Entity e) {
  final v = e.value.contains(':')
      ? e.value.substring(e.value.indexOf(':') + 1)
      : e.value;
  return v.startsWith('+62') ? '0${v.substring(3)}' : v;
}

/// "Bagikan hasil" (PRD F-09 AC7): a short summary without numbers in full or
/// message text.
String shareText(ScanVerdict scan, RulesPack? pack) {
  final v = scan.overall;
  final level = switch (v.level) {
    RiskLevel.danger => 'BAHAYA',
    RiskLevel.caution => 'WASPADA',
    RiskLevel.safe => 'Belum ditemukan tanda bahaya',
  };
  final subject = v.entity.type == EntityType.text
      ? 'Sebuah pesan'
      : subjectOf(v.entity);
  final modus = [for (final c in v.modusCodes) ?pack?.modus[c]?.title];
  return [
    'Hasil cek CekDulu: $level (${v.score}/100)',
    subject,
    if (v.signals.isNotEmpty) 'Alasan utama: ${v.signals.first.title}',
    if (modus.isNotEmpty) 'Modus mirip: ${modus.join(', ')}',
    'Hasil ini indikasi otomatis, bukan kepastian.',
  ].join('\n');
}
