import 'dart:math';

import '../analyzers/apk_signal_mapper.dart';
import '../entities/apk_report.dart';
import '../entities/rules_pack.dart';
import '../entities/verdict.dart';
import '../risk/risk_engine.dart';

enum ScanStep { readFile, checkPermissions, reputation, compose }

enum StepStatus { waiting, running, done, skipped }

/// Runs one check end to end (ARCHITECTURE §8.1). Platform work is injected.
class ScanOrchestrator {
  ScanOrchestrator({required this.pack, required this.inspectApk});

  final RulesPack pack;
  final Future<ApkReport> Function(String path, String name) inspectApk;

  Future<ScanVerdict> runApk(
    String path,
    String name,
    void Function(ScanStep step, StepStatus status) onStep,
  ) async {
    onStep(ScanStep.readFile, StepStatus.running);
    final report = await inspectApk(path, name);
    onStep(ScanStep.readFile, StepStatus.done);

    onStep(ScanStep.checkPermissions, StepStatus.running);
    final signals = ApkSignalMapper(pack).map(report);
    onStep(ScanStep.checkPermissions, StepStatus.done);

    // shortcut: VirusTotal hash lookup comes with POST /signals/batch in M2;
    // until then the step is skipped and confidence stays "medium".
    onStep(ScanStep.reputation, StepStatus.skipped);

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
      },
    );
    final verdict = RiskEngine(pack).evaluate(entity, signals);
    onStep(ScanStep.compose, StepStatus.done);

    return ScanVerdict(
      id: newScanId(),
      overall: verdict,
      entities: [verdict],
      rulesVersion: pack.version,
      createdAt: DateTime.now(),
    );
  }

  // shortcut: in-memory id; switch to a UUID when history is persisted (M6).
  static String newScanId() =>
      '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}'
      '${Random().nextInt(1 << 20).toRadixString(36)}';
}
