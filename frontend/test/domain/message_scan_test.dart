import 'dart:convert';
import 'dart:io';

import 'package:cekdulu/domain/analyzers/link_local_analyzer.dart';
import 'package:cekdulu/domain/analyzers/text_analyzer.dart';
import 'package:cekdulu/domain/entities/apk_report.dart';
import 'package:cekdulu/domain/entities/remote_signals.dart';
import 'package:cekdulu/domain/entities/rules_pack.dart';
import 'package:cekdulu/domain/entities/verdict.dart';
import 'package:cekdulu/domain/extraction/entity_extractor.dart';
import 'package:cekdulu/domain/scan/scan_orchestrator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final pack = RulesPack.fromJson(
    jsonDecode(File('assets/rules/default_rules_pack.json').readAsStringSync())
        as Map<String, dynamic>,
  );

  group('EntityExtractor', () {
    const x = EntityExtractor();

    test('finds links with and without a scheme', () {
      expect(
        x.links(
          'Klaim di bit.ly/promo-bca, info www.bca.co.id atau https://a.xyz/login.',
        ),
        ['bit.ly/promo-bca', 'www.bca.co.id', 'https://a.xyz/login'],
      );
    });

    test('ignores money, names and e-mail addresses', () {
      expect(
        x.links('Transfer Rp.50.000 a.n. Budi S.Kom ke budi@gmail.com'),
        isEmpty,
      );
    });

    // OCR output from the phone (PRD §10.2): wrapped lines and stray spaces.
    test('rejoins links split by OCR', () {
      expect(x.links('isi formulir di bca-tarif-\nbaru.click paling lambat'), [
        'bca-tarif-baru.click',
      ]);
      expect(x.links('sekarang di\nrupiahkilat. app/apk\nCS 24 jam'), [
        'rupiahkilat.app/apk',
      ]);
      expect(x.links('anak-\nanak. Besok kita ke sana'), isEmpty);
    });
  });

  group('TextAnalyzer', () {
    final a = TextAnalyzer(pack);
    Set<String> codes(String t) => {for (final s in a.analyze(t)) s.code};

    test('catches an OTP request with urgency and impersonation', () {
      expect(
        codes(
          'Kami dari Bank BCA. Mohon segera kirimkan kode OTP yang masuk ke HP anda.',
        ),
        containsAll(['TXT_OTP_REQUEST', 'TXT_URGENCY', 'TXT_IMPERSONATION']),
      );
    });

    test('does not flag advice not to share the OTP', () {
      expect(
        codes(
          'JANGAN BERIKAN kode OTP kepada siapa pun, termasuk petugas bank.',
        ),
        isNot(contains('TXT_OTP_REQUEST')),
      );
    });

    test('keeps the matched position for highlighting', () {
      const text = 'Halo. Selamat anda terpilih mendapat hadiah mobil.';
      final s = a.analyze(text).firstWhere((s) => s.code == 'TXT_PRIZE');
      final start = s.evidence['start']! as int;
      final end = s.evidence['end']! as int;
      expect(text.substring(start, end).toLowerCase(), startsWith('selamat'));
    });

    test('ordinary chat yields nothing', () {
      expect(codes('Nanti sore jadi ketemu di kafe? Aku bawa kue.'), isEmpty);
    });
  });

  group('LinkLocalAnalyzer', () {
    final a = LinkLocalAnalyzer(pack);
    Set<String> codes(String l) => {for (final s in a.analyze(l)) s.code};

    test('structure rules work offline', () {
      expect(codes('bit.ly/x'), {'LINK_SHORTENER'});
      expect(codes('https://hadiah.xyz/klaim'), {
        'LINK_RISKY_TLD',
        'LINK_CREDENTIAL_PATH',
      });
      expect(codes('http://203.0.113.5/login'), {
        'LINK_IP_HOST',
        'LINK_CREDENTIAL_PATH',
      });
      expect(codes('https://a.site/Undangan.apk'), {'LINK_APK_DOWNLOAD'});
      expect(codes('https://xn--bc-7ka.com'), {'LINK_HOMOGRAPH'});
      expect(codes('https://www.tokopedia.com'), isEmpty);
    });

    test('loan-sounding domains, except licensed lenders and brands', () {
      expect(codes('https://danakilat-cair.xyz/daftar'), {
        'LINK_RISKY_TLD',
        'LINK_LOAN_UNLICENSED',
      });
      expect(codes('pinjam-cepat.com'), {'LINK_LOAN_UNLICENSED'});
      // OJK list: p2p.danamas.co.id; brand list: dana.id.
      expect(codes('https://danamas.co.id'), isEmpty);
      expect(codes('https://www.p2p.danamas.co.id/'), isEmpty);
      expect(codes('https://www.dana.id'), isEmpty);
    });
  });

  group('ScanOrchestrator.runMessage', () {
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

    test('online: link signals from the server, combined result is the riskiest part', () async {
      final v = await withServer({
        'u0': const RemoteResult(
          status: 'ok',
          signals: [
            Signal(
              'LINK_BRAND_IMPERSONATION',
              confidence: .9,
              source: SignalSource.server,
            ),
            Signal('LINK_DOMAIN_VERY_NEW', source: SignalSource.server),
          ],
          info: {'final_domain': 'bca-promo.xyz'},
        ),
      }).runMessage('Tarif transfer baru! Pilih di bca-promo.xyz', (_, _) {});

      expect(v.entities.map((e) => e.entity.type), [
        EntityType.text,
        EntityType.url,
      ]);
      final link = v.entities[1];
      expect(
        link.signals.map((s) => s.signal.code),
        contains('COMBO_FRESH_PHISH'),
      );
      expect(link.confidence, Confidence.high);
      expect(v.overall.level, RiskLevel.danger);
      expect(v.overall.score, link.score);
    });

    test(
      'offline: links get low confidence and the check still finishes',
      () async {
        final steps = <ScanStep, StepStatus>{};
        final v = await withServer(null)
            .runMessage('Cek di bit.ly/abc', (s, st) => steps[s] = st);
        expect(steps[ScanStep.checkServer], StepStatus.skipped);
        expect(v.entities.single.entity.type, EntityType.url);
        expect(v.overall.confidence, Confidence.low);
      },
    );

    test(
      'cross-entity combo: lure text + link that downloads an APK',
      () async {
        final v =
            await withServer({
              'u0': const RemoteResult(
                status: 'ok',
                signals: [
                  Signal('LINK_APK_DOWNLOAD', source: SignalSource.server),
                ],
              ),
            }).runMessage(
              'Silakan buka undangan di https://files.example/u',
              (_, _) {},
            );

        final message = v.entities.firstWhere(
          (e) => e.entity.type == EntityType.text,
        );
        expect(
          message.signals.map((s) => s.signal.code),
          contains('COMBO_LINK_TO_APK'),
        );
        expect(v.overall.level, RiskLevel.danger);
      },
    );

    test('text without links is judged on its own', () async {
      final v = await withServer(null)
          .runMessage('Halo, apa kabar?', (_, _) {});
      expect(v.entities.single.entity.type, EntityType.text);
      expect(v.overall.level, RiskLevel.safe);
    });
  });
}
