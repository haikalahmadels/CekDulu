import 'dart:convert';
import 'dart:io';

import 'package:cekdulu/domain/entities/rules_pack.dart';
import 'package:cekdulu/domain/entities/verdict.dart';
import 'package:cekdulu/features/evidence_pdf/data/evidence_pdf.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;

void main() {
  final pack = RulesPack.fromJson(
    jsonDecode(File('assets/rules/default_rules_pack.json').readAsStringSync())
        as Map<String, dynamic>,
  );
  pw.Font font(String f) => pw.Font.ttf(
    File('assets/fonts/$f').readAsBytesSync().buffer.asByteData(),
  );

  ScanVerdict verdict() {
    const account = Entity(
      EntityType.bankAccount,
      '014:9990001234',
      details: {'Bank / e-wallet': 'BCA'},
    );
    const signal = ScoredSignal(
      signal: Signal('ID_VERIFIED_REPORTED'),
      title: 'Sudah dilaporkan banyak orang',
      explanation: 'Nomor ini sudah dilaporkan banyak orang.',
      technicalNote: '',
      weight: 1,
      override: true,
      modus: ['MOD_JUAL_BELI'],
    );
    const ev = EntityVerdict(
      entity: account,
      score: 85,
      level: RiskLevel.danger,
      confidence: Confidence.high,
      signals: [signal],
      modusCodes: ['MOD_JUAL_BELI'],
    );
    return ScanVerdict(
      id: 'abc123',
      overall: ev,
      entities: const [ev],
      rulesVersion: 't',
      createdAt: DateTime.utc(2026, 12, 2, 8, 10),
    );
  }

  test('verdict JSON round-trips (history stores it)', () {
    final v = verdict();
    final back = ScanVerdict.fromJson(
      jsonDecode(jsonEncode(v.toJson())) as Map<String, dynamic>,
    );
    expect(back.overall.entity.value, '014:9990001234');
    expect(back.overall.signals.single.override, isTrue);
    expect(back.createdAt.toUtc(), v.createdAt);
  });

  test('full number with bank name, local phone format, WIB time', () {
    expect(
      EvidencePdf.fullValue(verdict().overall.entity, pack),
      'BCA 9990001234',
    );
    expect(
      EvidencePdf.fullValue(
        const Entity(EntityType.phone, '+6281234567890'),
        pack,
      ),
      '081234567890',
    );
    expect(
      EvidencePdf.wib(DateTime.utc(2026, 12, 2, 8, 10)),
      '2 Desember 2026, 15.10 WIB',
    );
  });

  test('builds a PDF document', () async {
    final bytes =
        await EvidencePdf(
          regular: font('PlusJakartaSans-Regular.ttf'),
          bold: font('PlusJakartaSans-Bold.ttf'),
        ).build(
          verdict(),
          pack,
          const EvidenceExtras(chronology: 'Saya transfer DP lalu diblokir.'),
        );
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    expect(bytes.length, greaterThan(1000));
  });
}
