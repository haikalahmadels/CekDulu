import 'package:cekdulu/app/app.dart';
import 'package:cekdulu/app/router.dart';
import 'package:cekdulu/core/rules/rules_providers.dart';
import 'package:cekdulu/domain/entities/verdict.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('home offers the APK check', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: CekDuluApp(listenForShares: false)),
    );
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel('Cek file aplikasi APK'), findsOneWidget);
  });

  testWidgets('danger result renders level, decision and findings at 2x text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    const entity = Entity(EntityType.apk, 'Undangan_Pernikahan.apk');
    const signal = ScoredSignal(
      signal: Signal('COMBO_OTP_STEALER'),
      title: 'Pola pencuri kode OTP',
      explanation: 'Aplikasi ini bisa mencuri kode OTP bank.',
      technicalNote: '',
      weight: .85,
      override: false,
      modus: [],
    );
    final scan = ScanVerdict(
      id: 'abc',
      overall: const EntityVerdict(
        entity: entity,
        score: 92,
        level: RiskLevel.danger,
        confidence: Confidence.medium,
        signals: [signal],
        modusCodes: [],
      ),
      entities: const [],
      rulesVersion: 'test',
      createdAt: DateTime(2026),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          verdictStoreProvider.overrideWithValue({'abc': scan}),
        ],
        child: const CekDuluApp(listenForShares: false),
      ),
    );
    router.go('/result/abc');
    await tester.pumpAndSettle();

    expect(find.text('Bahaya'), findsOneWidget);
    expect(find.textContaining('Jangan instal.'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Pola pencuri kode OTP'), 300);
    expect(find.text('Pola pencuri kode OTP'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
