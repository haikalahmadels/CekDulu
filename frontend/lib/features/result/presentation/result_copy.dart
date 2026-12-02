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
    _ => ('Jangan ikuti pesan ini.', 'Hati-hati dengan pesan ini.'),
  };
  return switch (v.level) {
    RiskLevel.danger => '$stop$top',
    RiskLevel.caution => '$careful$top',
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

/// Short subject for cards: long messages become a quoted excerpt.
String subjectOf(Entity e) {
  if (e.type != EntityType.text) return e.value;
  final flat = e.value.replaceAll(RegExp(r'\s+'), ' ').trim();
  return '"${flat.length > 80 ? '${flat.substring(0, 80)}…' : flat}"';
}
