import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../domain/entities/rules_pack.dart';
import '../../domain/entities/verdict.dart';
import '../network/api_client.dart';

const _bundled = 'assets/rules/default_rules_pack.json';

Future<File> _cacheFile() async =>
    File('${(await getApplicationSupportDirectory()).path}/rules_pack.json');

/// The rules in use: the last pack downloaded from the server, else the
/// bundled one, so checks work offline from the first launch (PRD §7.6).
final rulesPackProvider = FutureProvider<RulesPack>((ref) async {
  try {
    final cached = await _cacheFile();
    if (await cached.exists()) {
      return RulesPack.fromJson(
        jsonDecode(await cached.readAsString()) as Map<String, dynamic>,
      );
    }
  } catch (e) {
    debugPrint('cached rules unreadable, using bundled: $e');
  }
  return RulesPack.fromJson(
    jsonDecode(await rootBundle.loadString(_bundled)) as Map<String, dynamic>,
  );
});

/// Checks the server version on app start and downloads the pack only when it
/// changed (API.md §7). Failures keep the current rules.
final rulesSyncProvider = FutureProvider<void>((ref) async {
  final dio = ref.read(dioProvider);
  try {
    final current = await ref.read(rulesPackProvider.future);
    final latest =
        (await dio.get<Map<String, dynamic>>('/rules/version')).data!['data']
            as Map<String, dynamic>;
    if (latest['checksum'] == current.checksum) return;

    final res = await dio.get<String>(
      '/rules/pack',
      options: Options(
        responseType: ResponseType.plain,
        headers: {
          if (current.checksum != null)
            'If-None-Match': '"${current.checksum}"',
        },
        validateStatus: (s) => s == 200 || s == 304,
      ),
    );
    if (res.statusCode == 304 || res.data == null) return;
    RulesPack.fromJson(
      jsonDecode(res.data!) as Map<String, dynamic>,
    ); // reject a pack we cannot read
    await (await _cacheFile()).writeAsString(res.data!, flush: true);
    ref.invalidate(rulesPackProvider);
  } catch (e) {
    debugPrint('rules sync skipped: $e');
  }
});

/// Verdicts of this session, by scan id.
// shortcut: in memory only; M6 persists them in Drift (scan_history).
final verdictStoreProvider = Provider<Map<String, ScanVerdict>>((ref) => {});
