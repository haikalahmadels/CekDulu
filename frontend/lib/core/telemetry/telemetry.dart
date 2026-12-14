import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/verdict.dart';
import '../../features/guardian/application/guardian_notifier.dart';
import '../../features/history/data/history_repository.dart';
import '../../features/settings/application/settings_controller.dart';
import '../config/env.dart';

/// Anonymous statistics (PRD F-17 AC6, API.md §14): kind, level, confidence
/// and modus codes per day. No content, numbers, links or device id. Queued
/// on the phone and sent in batches when the app starts.
class Telemetry {
  Telemetry(this._ref);

  final Ref _ref;
  static const _key = 'telemetry_queue';

  Future<void> record(ScanVerdict v, {required String inputType}) async {
    final s = await _ref.read(settingsProvider.future);
    if (!s.shareStats || s.offlineOnly) return;
    final repo = _ref.read(historyRepositoryProvider);
    final d = v.createdAt.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    final queue = _decode(await repo.setting(_key))
      ..add({
        'day': '${d.year}-${two(d.month)}-${two(d.day)}',
        'scan_type': scanTypeOf(v, inputType),
        'level': v.overall.level.name,
        'confidence': v.overall.confidence.name,
        'offline': v.entities.any((e) => e.failedSources.contains('server')),
        'modus_codes': v.overall.modusCodes.take(2).toList(),
      });
    // Never let an unsent queue grow without bound.
    await repo.setSetting(
      _key,
      jsonEncode(
        queue.length > 200 ? queue.sublist(queue.length - 200) : queue,
      ),
    );
  }

  Future<void> flush() async {
    final s = await _ref.read(settingsProvider.future);
    final repo = _ref.read(historyRepositoryProvider);
    if (!s.shareStats) {
      await repo.setSetting(_key, '[]'); // turned off: drop what was waiting
      return;
    }
    if (s.offlineOnly) return;
    final cutoff = DateTime.now().subtract(const Duration(days: 6));
    final queue = _decode(await repo.setting(_key))
        .where((e) => DateTime.parse(e['day'] as String).isAfter(cutoff))
        .toList();
    if (queue.isEmpty) return;
    // A plain client: no account token and no device id ride along.
    final dio = Dio(
      BaseOptions(
        baseUrl: Env.apiBaseUrl,
        connectTimeout: const Duration(seconds: 5),
        headers: {'Accept': 'application/json'},
      ),
    );
    try {
      for (var i = 0; i < queue.length; i += 50) {
        await dio.post<void>(
          '/telemetry/events',
          data: {
            'events': queue.sublist(
              i,
              i + 50 > queue.length ? queue.length : i + 50,
            ),
          },
        );
      }
      await repo.setSetting(_key, '[]');
    } catch (e) {
      debugPrint('telemetry not sent: $e');
    }
  }

  static List<Map<String, dynamic>> _decode(String? s) => s == null
      ? []
      : [
          for (final x in jsonDecode(s) as List)
            Map<String, dynamic>.from(x as Map),
        ];
}

final telemetryProvider = Provider<Telemetry>(Telemetry.new);
