import 'dart:convert';

import 'package:cekdulu/core/storage/app_database.dart';
import 'package:cekdulu/core/telemetry/telemetry.dart';
import 'package:cekdulu/domain/entities/verdict.dart';
import 'package:cekdulu/features/history/data/history_repository.dart';
import 'package:cekdulu/features/settings/application/settings_controller.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late ProviderContainer c;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    c = ProviderContainer(
      overrides: [
        historyRepositoryProvider.overrideWithValue(HistoryRepository(db)),
      ],
    );
  });
  tearDown(() async {
    c.dispose();
    await db.close();
  });

  ScanVerdict scan() {
    final v = EntityVerdict(
      entity: const Entity(EntityType.phone, '+6281234567890'),
      score: 90,
      level: RiskLevel.danger,
      confidence: Confidence.high,
      signals: const [],
      modusCodes: const ['MOD_OTP'],
    );
    return ScanVerdict(
      id: 'x',
      overall: v,
      entities: [v],
      rulesVersion: 't',
      createdAt: DateTime(2026, 12, 3, 9),
    );
  }

  test('queues anonymous counts only, and nothing once turned off', () async {
    final repo = c.read(historyRepositoryProvider);
    await c.read(telemetryProvider).record(scan(), inputType: 'manual');
    final queued = await repo.setting('telemetry_queue');
    expect(jsonDecode(queued!), [
      {
        'day': '2026-12-03',
        'scan_type': 'identifier',
        'level': 'danger',
        'confidence': 'high',
        'offline': false,
        'modus_codes': ['MOD_OTP'],
      },
    ]);
    expect(queued, isNot(contains('81234567890')));

    await c.read(settingsProvider.future);
    await c.read(settingsProvider.notifier).setShareStats(false);
    await c.read(telemetryProvider).flush(); // drops the waiting queue
    await c.read(telemetryProvider).record(scan(), inputType: 'manual');
    expect(await repo.setting('telemetry_queue'), '[]');
  });
}
