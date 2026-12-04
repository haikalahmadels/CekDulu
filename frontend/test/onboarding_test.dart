import 'package:cekdulu/app/app.dart';
import 'package:cekdulu/app/router.dart';
import 'package:cekdulu/core/storage/app_database.dart';
import 'package:cekdulu/features/history/data/history_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// S-02 → S-03: three pages, then the statistics choice is saved and the
/// app opens on Beranda (PRD F-17 AC6).
void main() {
  testWidgets('onboarding saves the statistics choice and opens home', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWith((ref) => db)],
        child: const CekDuluApp(listenForShares: false),
      ),
    );
    router.go('/onboarding');
    await tester.pumpAndSettle();

    expect(find.text('Ragu dengan pesan, file, atau nomor?'), findsOneWidget);
    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mulai'));
    await tester.pumpAndSettle();

    expect(find.text('Privasi Anda'), findsOneWidget);
    await tester.tap(find.byType(Switch)); // turn statistics off
    await tester.pump();
    await tester.tap(find.text('Setuju dan mulai'));
    await tester.pumpAndSettle();

    expect(find.text('Tempel pesan, link, atau nomor…'), findsOneWidget);
    final repo = HistoryRepository(db);
    expect(await repo.setting('share_stats'), 'false');
    expect(await repo.setting('stats_notice_seen'), 'true');
  });
}
