import '../../../domain/entities/verdict.dart';

/// Decision sentence per level (DESIGN §9.3), from the strongest finding.
String decisionSentence(EntityVerdict v) {
  final top = v.signals.isEmpty ? null : v.signals.first.explanation;
  final isApk = v.entity.type == EntityType.apk;
  return switch (v.level) {
    RiskLevel.danger =>
      '${isApk ? 'Jangan instal.' : 'Jangan lanjutkan.'} $top',
    RiskLevel.caution =>
      '${isApk ? 'Hati-hati, jangan instal dulu.' : 'Hati-hati.'} $top',
    RiskLevel.safe when v.confidence == Confidence.low =>
      'Belum ditemukan tanda bahaya. Tetap berhati-hati.',
    RiskLevel.safe =>
      'Belum ditemukan tanda bahaya. Tetap pastikan pengirimnya Anda kenal.',
  };
}

/// "Yang perlu Anda lakukan" for an APK (DESIGN §4.1).
List<String> apkSteps(RiskLevel level) => switch (level) {
  RiskLevel.danger => const [
    'Jangan buka atau instal file ini.',
    'Hapus pesan dan file ini.',
    'Blokir dan laporkan pengirimnya.',
  ],
  RiskLevel.caution => const [
    'Jangan instal dulu.',
    'Tanyakan langsung ke pengirim lewat telepon, atau ke orang yang Anda percaya.',
    'Kalau masih ragu, hapus saja file ini.',
  ],
  RiskLevel.safe => const [
    'Pastikan Anda kenal pengirimnya.',
    'Sebisa mungkin, pasang aplikasi hanya dari Play Store.',
  ],
};
