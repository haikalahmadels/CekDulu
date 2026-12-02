import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/platform/platform_channels.dart';
import '../core/rules/rules_providers.dart';
import '../domain/entities/scan_input.dart';
import 'router.dart';
import 'theme/app_theme.dart';

class CekDuluApp extends ConsumerStatefulWidget {
  const CekDuluApp({super.key, this.listenForShares = true});

  /// Off in widget tests, which have no platform side or server.
  final bool listenForShares;

  @override
  ConsumerState<CekDuluApp> createState() => _CekDuluAppState();
}

class _CekDuluAppState extends ConsumerState<CekDuluApp> {
  @override
  void initState() {
    super.initState();
    if (!widget.listenForShares) return;
    ref.read(
      rulesSyncProvider,
    ); // PRD §7.6: fetch newer rules in the background
    // PRD F-01: a share opens the check right away, cold or warm start.
    IntakeChannel.initial().then((input) {
      if (input != null) _open(input);
    });
    IntakeChannel.listen(_open);
  }

  void _open(ScanInput input) => router.push('/scan', extra: input);

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'CekDulu',
      theme: AppTheme.light(),
      routerConfig: router,
    );
  }
}
