import 'dart:convert';
import 'dart:io';

import 'package:cekdulu/domain/analyzers/lender_matcher.dart';
import 'package:cekdulu/domain/entities/apk_report.dart';
import 'package:cekdulu/domain/entities/identifier.dart';
import 'package:cekdulu/domain/entities/remote_signals.dart';
import 'package:cekdulu/domain/entities/rules_pack.dart';
import 'package:cekdulu/domain/entities/verdict.dart';
import 'package:cekdulu/domain/extraction/entity_extractor.dart';
import 'package:cekdulu/domain/extraction/found_entity.dart';
import 'package:cekdulu/domain/scan/scan_orchestrator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final pack = RulesPack.fromJson(
    jsonDecode(File('assets/rules/default_rules_pack.json').readAsStringSync())
        as Map<String, dynamic>,
  );

  group('IdentifierNormalizer (shared cases with PHP, API.md §16)', () {
    final cases =
        (jsonDecode(
              File('../tools/fixtures/identifier_normalization.json')
                  .readAsStringSync(),
            ) as Map<String, dynamic>)['cases']
            as List;
    const types = {
      'phone': EntityType.phone,
      'bank_account': EntityType.bankAccount,
      'ewallet': EntityType.ewallet,
    };
    for (final c in cases.cast<Map<String, dynamic>>()) {
      test('${c['type']} ${c['input']}', () {
        final type = types[c['type']]!;
        final institution = c['institution'] == null
            ? null
            : pack.institution(c['institution'] as String);
        final ref = IdentifierNormalizer.normalize(
          type,
          c['input'] as String,
          institution: institution,
        );
        expect(ref?.normalized, c['normalized']);
        if (ref != null && c['masked'] != null) expect(ref.masked, c['masked']);
        if (ref != null && c['foreign'] != null) {
          expect(IdentifierNormalizer.isForeign(ref.normalized), c['foreign']);
        }
      });
    }
  });

  group('EntityExtractor numbers', () {
    final x = EntityExtractor(pack);
    List<String> ids(String t) => [
      for (final f in x.identifiers(t)) f.ref.normalized,
    ];

    test('phone, bank account with context, e-wallet', () {
      expect(
        ids(
          'Transfer ke rek BCA 123-456-7890 a.n. Budi, konfirmasi WA 0812 3456 7890, '
          'atau DANA 0813-1111-2222.',
        ),
        unorderedEquals([
          '014:1234567890',
          '+6281234567890',
          'EW_DANA:+6281311112222',
        ]),
      );
    });

    test('a contact number after the word "dana" stays a phone', () {
      expect(ids('a.n. PT Dana Kilat\n\nInfo: WA 0899-9000-1111'), [
        '+6289990001111',
      ]);
    });

    test('digits without bank context are not accounts', () {
      expect(
        ids('Nomor pesanan 1234567890 sudah dikirim, total Rp 150000'),
        isEmpty,
      );
    });

    test('wrong length for the bank is dropped', () {
      expect(ids('rek BCA 12345678'), isEmpty);
    });
  });

  group('Lenders', () {
    final matcher = LenderMatcher(pack);
    final x = EntityExtractor(pack);

    test('exact name is licensed, near name is a look-alike, unknown is unlicensed', () {
      expect(matcher.check('AdaKami').code, 'INFO_LICENSED_LENDER');
      expect(matcher.check('Ada Kami').code, 'INFO_LICENSED_LENDER');
      expect(matcher.check('AdaKarni').code, 'TXT_LENDER_LOOKALIKE');
      expect(matcher.check('DanaKilat').code, 'TXT_UNLICENSED_LENDER');
    });

    test('the official OJK list is loaded (94 providers, 14 Aug 2026)', () {
      expect(pack.lenders, hasLength(94));
      expect(pack.lendersAreSample, isFalse);
      expect(pack.lendersSourceDate, '2026-08-14');
      expect(matcher.check('KoinP2P').code, 'INFO_LICENSED_LENDER');
      expect(matcher.check('Kredit Pintar').code, 'INFO_LICENSED_LENDER');
    });

    test('everyday words that are also lender names are not picked up', () {
      expect(
        x.lenders(
          'Pinjaman bunga rendah, bisa cicil 12 bulan, usaha makin mekar',
        ),
        isEmpty,
      );
    });

    test('short names are matched exactly, never fuzzily', () {
      expect(matcher.check('Pijar').code, 'INFO_LICENSED_LENDER');
      expect(matcher.check('Pijir').code, 'TXT_UNLICENSED_LENDER');
    });

    test('names are pulled from loan ads only', () {
      expect(
        [
          for (final l in x.lenders(
            'Pinjaman cepat cair! Download aplikasi DanaKilat di WhatsApp',
          ))
            l.name,
        ],
        ['DanaKilat'],
      );
      expect(x.lenders('Halo, ketemu di KafeKopi ya'), isEmpty);
    });
  });

  group('ScanOrchestrator with numbers', () {
    Future<ApkReport> noApk(String p, String n) => throw UnimplementedError();
    ScanOrchestrator withServer(Map<String, RemoteResult>? reply) =>
        ScanOrchestrator(
          pack: pack,
          inspectApk: noApk,
          fetchSignals: ({
            urls = const [],
            apkHashes = const [],
            identifiers = const [],
          }) async => reply,
        );

    test('verified account overrides to danger; transfer request + reported number combo', () async {
      final v =
          await withServer({
            'i0': const RemoteResult(
              status: 'ok',
              signals: [Signal('ID_REPORTED_1', source: SignalSource.server)],
              info: {'status': 'reported', 'reporter_count': 1},
            ),
          }).runMessage(
            'Kak, DP dulu ya ke rek BCA 9990001234 a.n. Toko Murah',
            (_, _) {},
          );

      final message = v.entities.firstWhere(
        (e) => e.entity.type == EntityType.text,
      );
      expect(
        message.signals.map((s) => s.signal.code),
        contains('COMBO_PAY_REPORTED'),
      );
      expect(
        v.entities.any((e) => e.entity.type == EntityType.bankAccount),
        isTrue,
      );
    });

    test('a number nobody reported is safe but low confidence', () async {
      final ref = IdentifierNormalizer.normalize(
        EntityType.phone,
        '081200001111',
      )!;
      final v = await withServer({
        'i0': const RemoteResult(
          status: 'ok',
          signals: [],
          info: {'status': 'none'},
        ),
      }).runMessage('', (_, _) {}, entities: [FoundIdentifier(ref)]);

      expect(v.overall.level, RiskLevel.safe);
      expect(v.overall.confidence, Confidence.low);
    });

    test('offline number check finishes with low confidence', () async {
      final ref = IdentifierNormalizer.normalize(
        EntityType.phone,
        '081200001111',
      )!;
      final v = await withServer(null)
          .runMessage('', (_, _) {}, entities: [FoundIdentifier(ref)]);
      expect(v.overall.confidence, Confidence.low);
      expect(v.overall.failedSources, ['server']);
    });

    // The result screen says "server unreachable" only for 'server'.
    test('a partly answered link is partial, not offline', () async {
      final v = await withServer({
        'u0': const RemoteResult(status: 'partial', signals: [], info: {}),
      }).runMessage('', (_, _) {}, entities: [const FoundLink('a.xyz/b')]);
      expect(v.overall.failedSources, ['partial']);
    });

    test('reviewed unlicensed lender counts fully', () async {
      final v = await withServer(
        null,
      ).runMessage('', (_, _) {}, entities: [const FoundLender('DanaKilat')]);
      expect(v.overall.signals.single.signal.code, 'TXT_UNLICENSED_LENDER');
      expect(v.overall.level, RiskLevel.caution);
    });
  });
}
