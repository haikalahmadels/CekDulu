import 'package:flutter/material.dart';

import 'router.dart';

class CekDuluApp extends StatelessWidget {
  const CekDuluApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'CekDulu',
      theme: ThemeData(colorSchemeSeed: const Color(0xFF1B5E9A)),
      routerConfig: router,
    );
  }
}
