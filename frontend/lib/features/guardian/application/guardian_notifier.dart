import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_error.dart';
import '../../../domain/entities/verdict.dart';
import '../../auth/application/auth_controller.dart';
import '../../history/data/history_repository.dart';
import '../../settings/application/settings_controller.dart';
import '../data/guardian_api.dart';

/// The alert body for a risky check: kind and level only, never content
/// (PRD F-14 AC5). Null when there is nothing to tell.
Map<String, dynamic>? guardianAlertPayload(
  ScanVerdict v, {
  required String inputType,
  String? eventId,
}) {
  final level = switch (v.overall.level) {
    RiskLevel.danger => 'danger',
    RiskLevel.caution => 'caution',
    RiskLevel.safe => null,
  };
  if (level == null) return null;
  return {
    'client_event_id': eventId ?? uuidV4(),
    'scan_type': scanTypeOf(v, inputType),
    'level': level,
    'modus_codes': v.overall.modusCodes.take(2).toList(),
    'occurred_at': v.createdAt.toUtc().toIso8601String(),
  };
}

/// API `ScanType` of a check: apk, link, identifier, text or image.
String scanTypeOf(ScanVerdict v, String inputType) =>
    switch ((inputType, v.overall.entity.type)) {
      ('image', _) => 'image',
      (_, EntityType.apk) => 'apk',
      (_, EntityType.url) => 'link',
      (_, EntityType.text) => 'text',
      _ => 'identifier',
    };

String uuidV4() {
  final r = Random.secure();
  final b = List<int>.generate(16, (_) => r.nextInt(256));
  b[6] = (b[6] & 0x0f) | 0x40;
  b[8] = (b[8] & 0x3f) | 0x80;
  final h = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
}

/// Sends guardian alerts; unsent ones wait in an outbox (ERD §7) and are
/// retried on the next start. The server drops duplicates by event id.
class GuardianNotifier {
  GuardianNotifier(this._ref);

  final Ref _ref;
  static const _outboxKey = 'guardian_outbox';

  /// Resolves true when a guardian was told, per scan id (for the result banner).
  final Map<String, Future<bool>> told = {};

  Future<bool> afterScan(ScanVerdict v, {required String inputType}) {
    return told[v.id] = _afterScan(v, inputType);
  }

  Future<bool> _afterScan(ScanVerdict v, String inputType) async {
    if (!await _allowed()) return false;
    final payload = guardianAlertPayload(v, inputType: inputType);
    if (payload == null) return false;
    try {
      return await _ref.read(guardianApiProvider).sendAlert(payload);
    } on ApiError catch (e) {
      if (e.code == 'NETWORK') await _queue(payload); // retried on next start
      debugPrint('guardian alert failed: $e');
      return false;
    }
  }

  Future<void> flushOutbox() async {
    if (!await _allowed()) return;
    final repo = _ref.read(historyRepositoryProvider);
    final pending = _decode(await repo.setting(_outboxKey));
    // The server only accepts events from the last 24 hours.
    final cutoff = DateTime.now().toUtc().subtract(const Duration(hours: 23));
    final left = <Map<String, dynamic>>[];
    for (final p in pending) {
      if (DateTime.parse(p['occurred_at'] as String).isBefore(cutoff)) continue;
      try {
        await _ref.read(guardianApiProvider).sendAlert(p);
      } catch (_) {
        left.add(p);
      }
    }
    await repo.setSetting(_outboxKey, jsonEncode(left));
  }

  Future<void> _queue(Map<String, dynamic> payload) async {
    final repo = _ref.read(historyRepositoryProvider);
    final pending = _decode(await repo.setting(_outboxKey))..add(payload);
    await repo.setSetting(_outboxKey, jsonEncode(pending));
  }

  Future<bool> _allowed() async {
    final settings = await _ref.read(settingsProvider.future);
    if (settings.offlineOnly) return false; // PRD F-17 AC5
    return await _ref.read(authProvider.future) != null;
  }

  static List<Map<String, dynamic>> _decode(String? s) => s == null
      ? []
      : [
          for (final x in jsonDecode(s) as List)
            Map<String, dynamic>.from(x as Map),
        ];
}

final guardianNotifierProvider = Provider<GuardianNotifier>(
  GuardianNotifier.new,
);
