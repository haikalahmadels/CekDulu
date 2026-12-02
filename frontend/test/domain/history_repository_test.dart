import 'package:cekdulu/core/storage/app_database.dart';
import 'package:cekdulu/domain/entities/verdict.dart';
import 'package:cekdulu/features/history/data/history_repository.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late HistoryRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = HistoryRepository(db);
  });
  tearDown(() => db.close());

  ScanVerdict verdict(String id, Entity e, RiskLevel level, DateTime at) {
    final ev = EntityVerdict(
      entity: e,
      score: level == RiskLevel.danger ? 90 : 10,
      level: level,
      confidence: Confidence.medium,
      signals: const [],
      modusCodes: const [],
    );
    return ScanVerdict(
      id: id,
      overall: ev,
      entities: [ev],
      rulesVersion: 't',
      createdAt: at,
    );
  }

  test(
    'saves, filters, searches and reopens checks; numbers in titles are masked',
    () async {
      final now = DateTime.now();
      await repo.save(
        verdict(
          'a',
          const Entity(EntityType.apk, 'Undangan.apk'),
          RiskLevel.danger,
          now,
        ),
        inputType: 'apk',
      );
      await repo.save(
        verdict(
          'b',
          const Entity(EntityType.text, 'Transfer ke rek 9990001234 ya'),
          RiskLevel.safe,
          now.add(const Duration(minutes: 1)),
        ),
        inputType: 'text',
      );
      await repo.save(
        verdict(
          'c',
          const Entity(EntityType.phone, '+6281234567890'),
          RiskLevel.safe,
          now.subtract(const Duration(minutes: 1)),
        ),
        inputType: 'manual',
      );

      final all = await repo.list();
      expect(all.map((r) => r.id), ['b', 'a', 'c']); // newest first
      expect(all.first.title, 'Transfer ke rek 999****234 ya');
      expect(all.last.title, '0812****7890');
      expect((await repo.list(level: RiskLevel.danger)).single.id, 'a');
      expect((await repo.list(type: EntityType.apk)).single.id, 'a');
      expect((await repo.list(query: 'undangan')).single.id, 'a');
      expect((await repo.find('a'))!.overall.entity.value, 'Undangan.apk');
    },
  );

  test('retention purges old checks; 0 keeps everything', () async {
    final now = DateTime.now();
    await repo.save(
      verdict(
        'old',
        const Entity(EntityType.apk, 'x.apk'),
        RiskLevel.safe,
        now.subtract(const Duration(days: 100)),
      ),
      inputType: 'apk',
    );
    await repo.save(
      verdict(
        'new',
        const Entity(EntityType.apk, 'y.apk'),
        RiskLevel.safe,
        now,
      ),
      inputType: 'apk',
    );

    await repo.setSetting('history_retention_days', '0');
    expect(await repo.purgeOld(), 0);

    await repo.setSetting('history_retention_days', '90');
    expect(await repo.purgeOld(), 1);
    expect((await repo.list()).single.id, 'new');
  });
}
