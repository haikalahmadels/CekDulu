import 'dart:math';

import '../analyzers/apk_signal_mapper.dart';
import '../analyzers/link_local_analyzer.dart';
import '../analyzers/text_analyzer.dart';
import '../entities/apk_report.dart';
import '../entities/remote_signals.dart';
import '../entities/rules_pack.dart';
import '../entities/verdict.dart';
import '../extraction/entity_extractor.dart';
import '../risk/risk_engine.dart';

enum ScanStep { prepare, analyzeLocal, checkServer, compose }

/// `skipped` = the server could not be asked; the result uses on-device checks.
enum StepStatus { waiting, running, done, skipped }

typedef OnStep = void Function(ScanStep step, StepStatus status);

/// Runs one check end to end (ARCHITECTURE §8.1). Platform and network are injected.
class ScanOrchestrator {
  ScanOrchestrator({
    required this.pack,
    required this.inspectApk,
    required this.fetchSignals,
  });

  final RulesPack pack;
  final Future<ApkReport> Function(String path, String name) inspectApk;
  final FetchSignals fetchSignals;

  RiskEngine get _engine => RiskEngine(pack);

  Future<ScanVerdict> runApk(String path, String name, OnStep onStep) async {
    onStep(ScanStep.prepare, StepStatus.running);
    final report = await inspectApk(path, name);
    onStep(ScanStep.prepare, StepStatus.done);

    onStep(ScanStep.analyzeLocal, StepStatus.running);
    final signals = ApkSignalMapper(pack).map(report);
    onStep(ScanStep.analyzeLocal, StepStatus.done);

    // Only the hash leaves the phone, never the file (PRD F-03 AC4).
    onStep(ScanStep.checkServer, StepStatus.running);
    final remote = report.sha256.isEmpty
        ? null
        : (await fetchSignals(apkHashes: [('apk', report.sha256)]))?['apk'];
    final online = remote != null && remote.usable;
    onStep(ScanStep.checkServer, online ? StepStatus.done : StepStatus.skipped);

    onStep(ScanStep.compose, StepStatus.running);
    final entity = Entity(
      EntityType.apk,
      name,
      details: {
        'Nama aplikasi': report.label,
        'Nama paket': report.packageName,
        'Versi': report.versionName,
        'Target Android (SDK)': report.targetSdk,
        'Ukuran': '${(report.sizeBytes / 1024 / 1024).toStringAsFixed(1)} MB',
        'SHA-256': report.sha256,
        if (online)
          'Antivirus (VirusTotal)': remote.info['found'] == true
              ? '${remote.info['malicious_count']} mesin menandai berbahaya'
              : 'Belum pernah dilaporkan',
      },
    );
    final verdict = _engine.evaluate(
      entity,
      [...signals, ...?remote?.signals],
      onlineChecked: online,
      failedSources: online && remote.status == 'ok'
          ? const []
          : const ['virustotal'],
    );
    onStep(ScanStep.compose, StepStatus.done);
    return _scan(verdict, [verdict]);
  }

  /// A shared or pasted message: its text plus every link in it (PRD F-08).
  Future<ScanVerdict> runMessage(String text, OnStep onStep) async {
    onStep(ScanStep.prepare, StepStatus.running);
    final links = const EntityExtractor().links(text);
    onStep(ScanStep.prepare, StepStatus.done);

    onStep(ScanStep.analyzeLocal, StepStatus.running);
    final textSignals = TextAnalyzer(pack).analyze(text);
    final linkAnalyzer = LinkLocalAnalyzer(pack);
    final localLinkSignals = [for (final l in links) linkAnalyzer.analyze(l)];
    onStep(ScanStep.analyzeLocal, StepStatus.done);

    onStep(ScanStep.checkServer, StepStatus.running);
    final remote = links.isEmpty
        ? const <String, RemoteResult>{}
        : await fetchSignals(
            urls: [for (final (i, l) in links.indexed) ('u$i', l)],
          );
    onStep(
      ScanStep.checkServer,
      remote == null ? StepStatus.skipped : StepStatus.done,
    );

    onStep(ScanStep.compose, StepStatus.running);
    final linkVerdicts = <EntityVerdict>[];
    for (final (i, link) in links.indexed) {
      final r = remote?['u$i'];
      final online = r != null && r.usable;
      final chain = (r?.info['redirect_chain'] as List?) ?? const [];
      linkVerdicts.add(
        _engine.evaluate(
          Entity(
            EntityType.url,
            link,
            details: {
              if (r?.info['final_domain'] != null)
                'Domain tujuan': r!.info['final_domain'],
              if (chain.length > 1)
                'Rantai pengalihan': chain
                    .map((h) => (h as Map)['url'])
                    .join('\n→ '),
            },
          ),
          [...localLinkSignals[i], ...?r?.signals],
          onlineChecked: online,
          failedSources: online && r.status != 'partial'
              ? const []
              : const ['server'],
          // PRD §7.2: a link checked only on the device says very little.
          minimalData: !online,
        ),
      );
    }

    final verdicts = [
      if (links.isEmpty || textSignals.isNotEmpty)
        _engine.evaluate(
          Entity(EntityType.text, text),
          textSignals,
          comboContext: {
            for (final v in linkVerdicts)
              for (final s in v.signals) s.signal.code,
          },
        ),
      ...linkVerdicts,
    ];
    onStep(ScanStep.compose, StepStatus.done);

    // PRD §7.2: overall = the riskiest part; confidence = lowest among the
    // parts at that level.
    final top = verdicts.reduce((a, b) => b.score > a.score ? b : a);
    final confidence = verdicts
        .where((v) => v.level == top.level)
        .map((v) => v.confidence)
        .reduce((a, b) => a.index <= b.index ? a : b);
    final overall = EntityVerdict(
      entity: top.entity,
      score: top.score,
      level: top.level,
      confidence: confidence,
      signals: top.signals,
      modusCodes: top.modusCodes,
      failedSources: top.failedSources,
    );
    return _scan(overall, verdicts);
  }

  ScanVerdict _scan(EntityVerdict overall, List<EntityVerdict> entities) =>
      ScanVerdict(
        id: newScanId(),
        overall: overall,
        entities: entities,
        rulesVersion: pack.version,
        createdAt: DateTime.now(),
      );

  // shortcut: in-memory id; switch to a UUID when history is persisted (M6).
  static String newScanId() =>
      '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}'
      '${Random().nextInt(1 << 20).toRadixString(36)}';
}
