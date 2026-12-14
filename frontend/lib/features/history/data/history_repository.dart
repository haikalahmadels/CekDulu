import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/rules/rules_providers.dart';
import '../../../core/storage/app_database.dart';
import '../../../domain/entities/identifier.dart';
import '../../../domain/entities/verdict.dart';

/// Local check history and settings (PRD F-11, F-17).
class HistoryRepository {
  const HistoryRepository(this._db);

  final AppDatabase _db;

  static const defaultRetentionDays = 90;

  Future<void> save(ScanVerdict v, {required String inputType}) async {
    await _db
        .into(_db.scanHistory)
        .insertOnConflictUpdate(
          ScanHistoryCompanion.insert(
            id: v.id,
            inputType: inputType,
            scanTypes: jsonEncode(
              {for (final e in v.entities) e.entity.type.name}.toList(),
            ),
            title: titleOf(v),
            level: v.overall.level.name,
            score: v.overall.score,
            confidence: v.overall.confidence.name,
            modusCodes: jsonEncode(v.overall.modusCodes),
            entityCount: v.entities.length,
            verdictJson: jsonEncode(v.toJson()),
            rulesVersion: v.rulesVersion,
            wasOffline: v.entities.any(
              (e) => e.failedSources.contains('server'),
            ),
            createdAt: v.createdAt.toUtc().millisecondsSinceEpoch,
          ),
        );
  }

  /// Newest first; [level] and [type] filter, [query] searches the title (F-11 AC2).
  Future<List<HistoryRow>> list({
    RiskLevel? level,
    EntityType? type,
    String query = '',
  }) {
    final q = _db.select(_db.scanHistory)
      ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]);
    if (level != null) q.where((t) => t.level.equals(level.name));
    if (type != null) q.where((t) => t.scanTypes.like('%"${type.name}"%'));
    if (query.trim().isNotEmpty) {
      q.where((t) => t.title.like('%${query.trim()}%'));
    }
    return q.get();
  }

  Future<ScanVerdict?> find(String id) async {
    final row = await (_db.select(
      _db.scanHistory,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    return row == null
        ? null
        : ScanVerdict.fromJson(
            jsonDecode(row.verdictJson) as Map<String, dynamic>,
          );
  }

  Future<void> delete(String id) =>
      (_db.delete(_db.scanHistory)..where((t) => t.id.equals(id))).go();

  Future<void> clear() => _db.delete(_db.scanHistory).go();

  /// Drops checks older than the retention setting; 0 keeps everything (F-11 AC4).
  Future<int> purgeOld({DateTime? now}) async {
    final days = await retentionDays();
    if (days == 0) return 0;
    final cutoff = (now ?? DateTime.now())
        .toUtc()
        .subtract(Duration(days: days))
        .millisecondsSinceEpoch;
    return (_db.delete(
      _db.scanHistory,
    )..where((t) => t.createdAt.isSmallerThanValue(cutoff))).go();
  }

  Future<int> retentionDays() async =>
      int.tryParse(await setting('history_retention_days') ?? '') ??
      defaultRetentionDays;

  Future<String?> setting(String key) async => (await (_db.select(
    _db.appSettings,
  )..where((t) => t.key.equals(key))).getSingleOrNull())?.value;

  Future<void> setSetting(String key, String value) => _db
      .into(_db.appSettings)
      .insertOnConflictUpdate(
        AppSettingsCompanion.insert(key: key, value: value),
      );

  /// List title: file name, domain, masked number, or a message excerpt.
  static String titleOf(ScanVerdict v) {
    final e = v.overall.entity;
    final title = switch (e.type) {
      EntityType.phone ||
      EntityType.bankAccount ||
      EntityType.ewallet => IdentifierNormalizer.mask(e.type, e.value),
      // Numbers inside a message are masked too (ERD §7.1).
      EntityType.text =>
        e.value.replaceAll(RegExp(r'\s+'), ' ').trim().replaceAllMapped(
          RegExp(r'\+?\d[\d .-]{6,}\d'),
          (m) {
            final digits = m[0]!.replaceAll(RegExp(r'\D'), '');
            return '${digits.substring(0, 3)}****${digits.substring(digits.length - 3)}';
          },
        ),
      _ => e.value,
    };
    final short = title.length > 80 ? '${title.substring(0, 80)}…' : title;
    return v.entities.length > 1 ? '$short (+${v.entities.length - 1})' : short;
  }
}

final historyRepositoryProvider = Provider<HistoryRepository>(
  (ref) => HistoryRepository(ref.watch(databaseProvider)),
);

/// A result by id: this session's memory first, then local history.
final verdictProvider = FutureProvider.family<ScanVerdict?, String>((
  ref,
  id,
) async {
  final inMemory = ref.read(verdictStoreProvider)[id];
  if (inMemory != null) return inMemory;
  final stored = await ref.read(historyRepositoryProvider).find(id);
  if (stored != null) ref.read(verdictStoreProvider)[id] = stored;
  return stored;
});
