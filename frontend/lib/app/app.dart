import 'package:flutter/material.dart';

import '../core/platform/platform_channels.dart';
import '../domain/entities/scan_input.dart';
import 'router.dart';
import 'theme/app_theme.dart';

class CekDuluApp extends StatefulWidget {
  const CekDuluApp({super.key, this.listenForShares = true});

  /// Off in widget tests, which have no platform side.
  final bool listenForShares;

  @override
  State<CekDuluApp> createState() => _CekDuluAppState();
}

class _CekDuluAppState extends State<CekDuluApp> {
  @override
  void initState() {
    super.initState();
    if (!widget.listenForShares) return;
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
