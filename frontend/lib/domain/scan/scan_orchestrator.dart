import 'dart:math';

import '../analyzers/apk_signal_mapper.dart';
import '../analyzers/link_local_analyzer.dart';
import '../analyzers/text_analyzer.dart';
import '../entities/apk_report.dart';
import '../entities/remote_signals.dart';
import '../entities/rules_pack.dart';
import '../entities/verdict.dart';
import '../analyzers/lender_matcher.dart';
import '../extraction/entity_extractor.dart';
import '../extraction/found_entity.dart';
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
        'Ukuran': report.sizeBytes < 1024 * 1024
            ? '${(report.sizeBytes / 1024).ceil()} KB'
            : '${(report.sizeBytes / 1024 / 1024).toStringAsFixed(1)} MB',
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
      // 'server': not reached; 'partial': reached, but a lookup failed.
      failedSources: !online
          ? const ['server']
          : remote.status == 'ok'
          ? const []
          : const ['partial'],
    );
    onStep(ScanStep.compose, StepStatus.done);
    return _scan(verdict, [verdict]);
  }

  /// A shared or pasted message, a screenshot's text, or a typed number
  /// (PRD F-05, F-06, F-08). [entities] replaces extraction when the user has
  /// already reviewed them (OCR review screen, manual input).
  Future<ScanVerdict> runMessage(
    String text,
    OnStep onStep, {
    List<FoundEntity>? entities,
  }) async {
    onStep(ScanStep.prepare, StepStatus.running);
    final reviewed = entities != null;
    final found = entities ?? EntityExtractor(pack).extract(text);
    final links = [
      for (final e in found)
        if (e is FoundLink) e.url,
    ];
    final ids = [
      for (final e in found)
        if (e is FoundIdentifier) e.ref,
    ];
    final lenders = [
      for (final e in found)
        if (e is FoundLender) e.name,
    ];
    onStep(ScanStep.prepare, StepStatus.done);

    onStep(ScanStep.analyzeLocal, StepStatus.running);
    final textSignals = text.trim().isEmpty
        ? const <Signal>[]
        : TextAnalyzer(pack).analyze(text);
    final linkAnalyzer = LinkLocalAnalyzer(pack);
    final localLinkSignals = [for (final l in links) linkAnalyzer.analyze(l)];
    final matcher = LenderMatcher(pack);
    // Names the user confirmed count fully; guessed ones a little less.
    final lenderSignals = [
      for (final n in lenders) matcher.check(n, confidence: reviewed ? 1 : .8),
    ];
    onStep(ScanStep.analyzeLocal, StepStatus.done);

    onStep(ScanStep.checkServer, StepStatus.running);
    final needsServer = links.isNotEmpty || ids.isNotEmpty;
    final remote = !needsServer
        ? const <String, RemoteResult>{}
        : await fetchSignals(
            urls: [for (final (i, l) in links.indexed) ('u$i', l)],
            identifiers: [for (final (i, id) in ids.indexed) ('i$i', id)],
          );
    onStep(
      ScanStep.checkServer,
      remote == null ? StepStatus.skipped : StepStatus.done,
    );

    onStep(ScanStep.compose, StepStatus.running);
    final parts = <EntityVerdict>[];
    for (final (i, link) in links.indexed) {
      final r = remote?['u$i'];
      final online = r != null && r.usable;
      final chain = (r?.info['redirect_chain'] as List?) ?? const [];
      parts.add(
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
          failedSources: !online
              ? const ['server']
              : r.status == 'partial'
              ? const ['partial']
              : const [],
          // PRD §7.2: a link checked only on the device says very little.
          minimalData: !online,
        ),
      );
    }
    for (final (i, id) in ids.indexed) {
      final r = remote?['i$i'];
      final online = r != null && r.status == 'ok';
      final status = r?.info['status'] as String?;
      parts.add(
        _engine.evaluate(
          Entity(
            id.type,
            id.normalized,
            details: {
              if (id.institution != null)
                'Bank / e-wallet': id.institution!.shortName,
              if (online)
                'Status di CekDulu': _statusLabel(
                  status,
                  r.info['reporter_count'],
                ),
              // Raw status for the report/dispute buttons; '_' keys are not displayed.
              if (online) '_status': status,
            },
          ),
          r?.signals ?? const [],
          onlineChecked: online,
          failedSources: online ? const [] : const ['server'],
          // PRD F-05 AC4: "no reports" is not "safe".
          minimalData: !online || status == 'none' || status == 'cleared',
        ),
      );
    }
    for (final (i, name) in lenders.indexed) {
      parts.add(
        _engine.evaluate(
          Entity(
            EntityType.lenderName,
            name,
            details: {
              // PRD F-07 AC4: say how current the list is.
              'Daftar pinjol berizin': pack.lendersAreSample
                  ? 'Data contoh, belum daftar resmi OJK'
                  : 'Data OJK per ${pack.lendersSourceDate ?? '-'}',
            },
          ),
          [lenderSignals[i]],
        ),
      );
    }

    final verdicts = [
      if (text.trim().isNotEmpty && (parts.isEmpty || textSignals.isNotEmpty))
        _engine.evaluate(
          Entity(EntityType.text, text),
          textSignals,
          // Cross-entity combos (PRD §7.4), e.g. transfer request + reported account.
          comboContext: {
            for (final v in parts)
              for (final s in v.signals) s.signal.code,
          },
        ),
      ...parts,
    ];
    onStep(ScanStep.compose, StepStatus.done);
    if (verdicts.isEmpty) {
      throw StateError('nothing to check');
    }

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

  static String _statusLabel(String? status, Object? count) => switch (status) {
    'verified' => 'Terverifikasi dilaporkan ($count pelapor)',
    'reported' => 'Dilaporkan $count orang',
    'under_review' => 'Laporan sedang ditinjau ulang',
    'cleared' => 'Disanggah dan dibersihkan',
    _ => 'Belum ada laporan',
  };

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
