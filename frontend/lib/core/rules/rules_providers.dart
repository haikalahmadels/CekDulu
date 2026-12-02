import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/rules_pack.dart';
import '../../domain/entities/verdict.dart';

/// Bundled rules pack, so checks work offline from first launch (PRD §7.6).
// shortcut: always the bundled asset; M2 adds GET /rules/version sync + cache.
final rulesPackProvider = FutureProvider<RulesPack>((ref) async {
  final raw = await rootBundle.loadString(
    'assets/rules/default_rules_pack.json',
  );
  return RulesPack.fromJson(jsonDecode(raw) as Map<String, dynamic>);
});

/// Verdicts of this session, by scan id.
// shortcut: in memory only; M6 persists them in Drift (scan_history).
final verdictStoreProvider = Provider<Map<String, ScanVerdict>>((ref) => {});
