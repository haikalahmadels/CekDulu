import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../domain/entities/rules_pack.dart';
import '../../../domain/entities/verdict.dart';

/// What the user adds before the PDF is made (DESIGN §11, S-19). All optional.
class EvidenceExtras {
  const EvidenceExtras({
    this.chronology = '',
    this.reporterName = '',
    this.reporterContact = '',
    this.attachments = const [],
  });

  final String chronology;
  final String reporterName;
  final String reporterContact;

  /// (file name, bytes) of screenshots the user picked.
  final List<(String, Uint8List)> attachments;
}

/// Builds the evidence summary on the device (PRD F-10 AC1): nothing goes to
/// a server. Numbers are written in full here because reporters need them (AC2).
class EvidencePdf {
  const EvidencePdf({required this.regular, required this.bold});

  final pw.Font regular;
  final pw.Font bold;

  static const _levels = {
    RiskLevel.danger: 'BAHAYA',
    RiskLevel.caution: 'WASPADA',
    RiskLevel.safe: 'AMAN',
  };
  static const _confidence = {
    Confidence.high: 'Tinggi',
    Confidence.medium: 'Sedang',
    Confidence.low: 'Rendah',
  };
  static const _types = {
    EntityType.apk: 'File aplikasi (APK)',
    EntityType.url: 'Link',
    EntityType.text: 'Isi pesan',
    EntityType.phone: 'Nomor HP',
    EntityType.bankAccount: 'Nomor rekening',
    EntityType.ewallet: 'E-wallet',
    EntityType.lenderName: 'Nama pinjol',
  };

  /// Indonesian time (WIB, UTC+7), independent of the phone's time zone.
  static String wib(DateTime t) {
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    final w = t.toUtc().add(const Duration(hours: 7));
    String two(int n) => n.toString().padLeft(2, '0');
    return '${w.day} ${months[w.month - 1]} ${w.year}, ${two(w.hour)}.${two(w.minute)} WIB';
  }

  /// "014:9990001234" → "BCA 9990001234", "+6281…" → "081…".
  static String fullValue(Entity e, RulesPack pack) {
    var v = e.value;
    String? where;
    if (v.contains(':')) {
      where = pack.institution(v.split(':').first)?.shortName;
      v = v.substring(v.indexOf(':') + 1);
    }
    if (v.startsWith('+62')) v = '0${v.substring(3)}';
    return where == null ? v : '$where $v';
  }

  Future<Uint8List> build(
    ScanVerdict v,
    RulesPack pack,
    EvidenceExtras extras,
  ) async {
    final doc = pw.Document(
      title: 'CekDulu — Ringkasan Pemeriksaan ${v.id}',
      theme: pw.ThemeData.withFont(base: regular, bold: bold),
    );
    final small = const pw.TextStyle(fontSize: 9);
    final h = pw.TextStyle(fontSize: 13, font: bold);
    final o = v.overall;
    final modus = [for (final c in o.modusCodes) pack.modus[c]?.title ?? c];
    final apiTypes = {
      for (final e in v.entities)
        switch (e.entity.type) {
          EntityType.phone => 'phone',
          EntityType.bankAccount => 'bank_account',
          EntityType.ewallet => 'ewallet',
          _ => '',
        },
    };
    final channels = pack.reportChannels
        .where((c) => c.appliesTo.any(apiTypes.contains))
        .toList();
    final apk = v.entities
        .where((e) => e.entity.type == EntityType.apk)
        .firstOrNull;

    pw.Widget section(String title, List<pw.Widget> body) => pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.SizedBox(height: 14),
        pw.Text(title, style: h),
        pw.SizedBox(height: 6),
        ...body,
      ],
    );

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.copyWith(
          marginLeft: 20 * PdfPageFormat.mm,
          marginRight: 20 * PdfPageFormat.mm,
          marginTop: 20 * PdfPageFormat.mm,
          marginBottom: 20 * PdfPageFormat.mm,
        ),
        footer: (ctx) => pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Expanded(
              child: pw.Text(
                'Dokumen ini adalah ringkasan pemeriksaan otomatis oleh aplikasi CekDulu, bukan hasil forensik resmi.',
                style: small,
              ),
            ),
            pw.Text('Hal. ${ctx.pageNumber}/${ctx.pagesCount}', style: small),
          ],
        ),
        build: (ctx) => [
          pw.Text(
            'CekDulu — Ringkasan Pemeriksaan',
            style: pw.TextStyle(fontSize: 18, font: bold),
          ),
          pw.Text(
            'ID: ${v.id}  ·  ${wib(v.createdAt)}  ·  Aturan versi ${v.rulesVersion}',
            style: small,
          ),
          pw.Divider(),
          pw.Text(
            'HASIL: ${_levels[o.level]} (${o.score}/100) · Keyakinan: ${_confidence[o.confidence]}',
            style: pw.TextStyle(fontSize: 14, font: bold),
          ),
          if (modus.isNotEmpty) pw.Text('Modus terkait: ${modus.join(', ')}'),
          section('1. Yang Diperiksa', [
            pw.TableHelper.fromTextArray(
              headers: ['Jenis', 'Nilai', 'Hasil'],
              headerStyle: pw.TextStyle(font: bold, fontSize: 10),
              cellStyle: const pw.TextStyle(fontSize: 10),
              data: [
                for (final e in v.entities)
                  [
                    _types[e.entity.type]!,
                    e.entity.type == EntityType.text
                        ? e.entity.value
                        : fullValue(e.entity, pack),
                    '${_levels[e.level]} (${e.score})',
                  ],
              ],
            ),
            if (apk != null) ...[
              pw.SizedBox(height: 6),
              for (final d in apk.entity.details.entries.where(
                (d) => d.value != null && !d.key.startsWith('_'),
              ))
                pw.Text('${d.key}: ${d.value}', style: small),
            ],
          ]),
          section('2. Temuan', [
            if (v.entities.every((e) => e.signals.isEmpty))
              pw.Text('Tidak ada temuan.')
            else
              pw.TableHelper.fromTextArray(
                headers: ['Temuan', 'Penjelasan', 'Bobot'],
                headerStyle: pw.TextStyle(font: bold, fontSize: 10),
                cellStyle: const pw.TextStyle(fontSize: 9),
                columnWidths: {
                  0: const pw.FlexColumnWidth(3),
                  1: const pw.FlexColumnWidth(6),
                  2: const pw.FlexColumnWidth(1.4),
                },
                data: [
                  for (final e in v.entities)
                    for (final s in e.signals)
                      [
                        s.title,
                        s.explanation,
                        s.override ? 'penentu' : s.weight.toStringAsFixed(2),
                      ],
                ],
              ),
          ]),
          section('3. Kronologi', [
            pw.Text(
              extras.chronology.trim().isEmpty
                  ? '(tidak diisi)'
                  : extras.chronology.trim(),
            ),
          ]),
          section('4. Data Pelapor', [
            pw.Text(
              'Nama: ${extras.reporterName.trim().isEmpty ? '-' : extras.reporterName.trim()}',
            ),
            pw.Text(
              'Kontak: ${extras.reporterContact.trim().isEmpty ? '-' : extras.reporterContact.trim()}',
            ),
          ]),
          section('5. Lampiran', [
            if (extras.attachments.isEmpty) pw.Text('(tidak ada lampiran)'),
            for (final (i, (name, bytes)) in extras.attachments.indexed) ...[
              pw.Text(
                'Lampiran ${i + 1}: $name',
                style: pw.TextStyle(font: bold, fontSize: 10),
              ),
              pw.Text('SHA-256: ${sha256.convert(bytes)}', style: small),
              pw.SizedBox(height: 4),
              pw.Image(
                pw.MemoryImage(bytes),
                height: 260,
                fit: pw.BoxFit.contain,
              ),
              pw.SizedBox(height: 8),
            ],
          ]),
          section('6. Ke Mana Melapor', [
            pw.Text(
              '• Bank atau penyedia e-wallet Anda, lewat nomor layanan resmi (blokir & laporan transaksi).',
            ),
            for (final c in channels) pw.Text('• ${c.name}: ${c.url}'),
            pw.Text(
              '• Kepolisian terdekat, dengan membawa dokumen ini dan bukti asli.',
            ),
          ]),
        ],
      ),
    );
    return doc.save();
  }
}
