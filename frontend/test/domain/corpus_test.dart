import 'dart:convert';
import 'dart:io';

import 'package:cekdulu/domain/entities/apk_report.dart';
import 'package:cekdulu/domain/entities/remote_signals.dart';
import 'package:cekdulu/domain/entities/rules_pack.dart';
import 'package:cekdulu/domain/entities/verdict.dart';
import 'package:cekdulu/domain/scan/scan_orchestrator.dart';
import 'package:flutter_test/flutter_test.dart';

/// PRD §10: golden corpus with the detection / false-positive targets of §10.2.
void main() {
  final pack = RulesPack.fromJson(
    jsonDecode(File('assets/rules/default_rules_pack.json').readAsStringSync())
        as Map<String, dynamic>,
  );
  final corpus = jsonDecode(
    File('test/fixtures/corpus.json').readAsStringSync(),
  ) as Map<String, dynamic>;

  ScanOrchestrator orchestrator({
    Map<String, ApkReport> apks = const {},
    RemoteResult? linkReply,
  }) => ScanOrchestrator(
    pack: pack,
    inspectApk: (path, name) async => apks[name]!,
    fetchSignals: ({
      urls = const [],
      apkHashes = const [],
      identifiers = const [],
    }) async => linkReply == null ? null : {'u0': linkReply},
  );

  Future<List<(String, String, RiskLevel, int)>> run() async {
    final out = <(String, String, RiskLevel, int)>[];
    for (final kind in ['risky', 'normal']) {
      for (final a in (corpus['apk'] as Map)[kind] as List) {
        final r = ApkReport.fromMap(a['report'] as Map<Object?, Object?>);
        final v = await orchestrator(apks: {a['name'] as String: r})
            .runApk('/x', a['name'] as String, (_, _) {});
        out.add(('apk', kind, v.overall.level, v.overall.score));
      }
      for (final l in (corpus['link'] as Map)[kind] as List) {
        final reply = RemoteResult(
          status: l['status'] as String,
          signals: [
            for (final s in l['server'] as List)
              Signal(
                s['code'] as String,
                confidence: (s['confidence'] as num).toDouble(),
                source: SignalSource.server,
              ),
          ],
        );
        final v = await orchestrator(linkReply: reply)
            .runMessage(l['url'] as String, (_, _) {});
        out.add(('link', kind, v.overall.level, v.overall.score));
      }
      // Messages offline: the worst case, no server help at all.
      for (final t in (corpus['text'] as Map)[kind] as List) {
        final v = await orchestrator().runMessage(t as String, (_, _) {});
        out.add(('text', kind, v.overall.level, v.overall.score));
      }
    }
    return out;
  }

  test('meets the PRD §10.2 targets', () async {
    final results = await run();
    double share(String kind, bool Function(RiskLevel) hit) {
      final s = results.where((r) => r.$2 == kind);
      return s.where((r) => hit(r.$3)).length / s.length;
    }

    bool atLeastCaution(RiskLevel l) => l != RiskLevel.safe;
    bool danger(RiskLevel l) => l == RiskLevel.danger;

    final report = StringBuffer('Korpus CekDulu (PRD §10)\n');
    for (final cat in ['apk', 'link', 'text']) {
      for (final kind in ['risky', 'normal']) {
        final s = results.where((r) => r.$1 == cat && r.$2 == kind).toList();
        report.writeln(
          '$cat/$kind: ${s.map((r) => '${r.$3.name[0].toUpperCase()}${r.$4}').join(' ')}',
        );
      }
    }
    final detect = share('risky', atLeastCaution);
    final dangerRate = share('risky', danger);
    final fpDanger = share('normal', danger);
    final fpCaution = share('normal', atLeastCaution);
    report
      ..writeln(
        'Deteksi (>= Waspada): ${(detect * 100).toStringAsFixed(1)}% (target >= 90)',
      )
      ..writeln(
        'Berbahaya -> Bahaya: ${(dangerRate * 100).toStringAsFixed(1)}% (target >= 75)',
      )
      ..writeln(
        'Positif palsu Bahaya: ${(fpDanger * 100).toStringAsFixed(1)}% (target <= 5)',
      )
      ..writeln(
        'Positif palsu >= Waspada: ${(fpCaution * 100).toStringAsFixed(1)}% (target <= 15)',
      );
    // ignore: avoid_print
    print(report);

    expect(detect, greaterThanOrEqualTo(.90));
    expect(dangerRate, greaterThanOrEqualTo(.75));
    expect(fpDanger, lessThanOrEqualTo(.05));
    expect(fpCaution, lessThanOrEqualTo(.15));
  });
}
