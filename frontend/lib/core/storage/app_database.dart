import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

part 'app_database.g.dart';

/// ERD §7.1: checks are kept on this phone only, never synced (PRD F-11 AC1).
@DataClassName('HistoryRow')
class ScanHistory extends Table {
  TextColumn get id => text()();
  TextColumn get inputType => text()(); // apk, text, image, manual
  TextColumn get scanTypes => text()(); // JSON array of entity types
  TextColumn get title => text()(); // numbers already masked
  TextColumn get level => text()();
  IntColumn get score => integer()();
  TextColumn get confidence => text()();
  TextColumn get modusCodes => text()(); // JSON array
  IntColumn get entityCount => integer()();
  TextColumn get verdictJson => text()();
  TextColumn get rulesVersion => text()();
  BoolColumn get wasOffline => boolean()();
  IntColumn get createdAt => integer()(); // epoch ms, UTC

  @override
  Set<Column> get primaryKey => {id};
}

/// ERD §7.5 key–value settings.
class AppSettings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

// shortcut: rules_cache, pdf_exports and outbox (ERD §7.3–7.4) are not tables yet:
// the rules pack is a cached file, PDFs are shared directly, and the outbox comes
// with guardian alerts (M7).
@DriftDatabase(tables: [ScanHistory, AppSettings])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'cekdulu'));

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await customStatement(
        'CREATE INDEX idx_history_level ON scan_history (level)',
      );
      await customStatement(
        'CREATE INDEX idx_history_created ON scan_history (created_at)',
      );
    },
  );
}

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});
