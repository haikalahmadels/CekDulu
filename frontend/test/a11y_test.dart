import 'package:cekdulu/app/app.dart';
import 'package:cekdulu/app/router.dart';
import 'package:cekdulu/core/rules/rules_providers.dart';
import 'package:cekdulu/core/storage/app_database.dart';
import 'package:cekdulu/domain/entities/app_user.dart';
import 'package:cekdulu/domain/entities/verdict.dart';
import 'package:cekdulu/features/auth/application/auth_controller.dart';
import 'package:cekdulu/features/guardian/data/guardian_api.dart';
import 'package:cekdulu/main.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _SignedIn extends AuthController {
  @override
  Future<AppUser?> build() async =>
      const AppUser(id: 2, name: 'Sri Wahyuni', email: 'sri@cekdulu.test');
}

const _overview = GuardianOverview(
  threshold: 'danger',
  pausedUntil: null,
  myGuardians: [
    GuardianLink(id: 3, status: 'active', isGuardian: false, name: 'Nadia'),
  ],
  pendingApprovals: [
    GuardianLink(
      id: 1,
      status: 'pending_approval',
      isGuardian: false,
      name: 'Budi Santoso',
    ),
  ],
  lookingAfter: [
    GuardianLink(
      id: 2,
      status: 'active',
      isGuardian: true,
      name: 'Ibu Sumarni',
      phone: '081234567890',
    ),
  ],
  unreadAlerts: 2,
  maxGuardians: 3,
);

final _scan = ScanVerdict(
  id: 'abc',
  overall: const EntityVerdict(
    entity: Entity(EntityType.apk, 'Undangan_Pernikahan.apk'),
    score: 92,
    level: RiskLevel.danger,
    confidence: Confidence.medium,
    signals: [
      ScoredSignal(
        signal: Signal('COMBO_OTP_STEALER'),
        title: 'Pola pencuri kode OTP',
        explanation: 'Aplikasi ini bisa mencuri kode OTP bank.',
        technicalNote: '',
        weight: .85,
        override: false,
        modus: [],
      ),
    ],
    modusCodes: [],
  ),
  entities: const [],
  rulesVersion: 'test',
  createdAt: DateTime(2026),
);

/// NFR-A1..A5 (PRD §8.5): every main screen at 2.0x text on a phone-sized
/// view, light and dark, with no overflow, 48 dp tap targets, labels and
/// 4.5:1 contrast.
void main() {
  const routes = [
    '/',
    '/history',
    '/guardian',
    '/more',
    '/modus',
    '/settings',
    '/settings/privacy',
    '/settings/about',
    '/input/text',
    '/input/identifier',
    '/auth/login',
    '/auth/register',
    '/result/abc',
    '/result/abc/emergency',
    '/guardian/join',
    '/onboarding',
    '/onboarding/privacy',
  ];

  for (final brightness in Brightness.values) {
    for (final route in routes) {
      testWidgets('a11y ${brightness.name} $route', (tester) async {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        tester.view
          ..physicalSize = const Size(1080, 2400)
          ..devicePixelRatio = 2.75;
        addTearDown(tester.view.reset);
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final semantics = tester.ensureSemantics();

        await tester.pumpWidget(
          ProviderScope(
            retry: noRetry,
            overrides: [
              authProvider.overrideWith(_SignedIn.new),
              guardianOverviewProvider.overrideWith((ref) async => _overview),
              verdictStoreProvider.overrideWithValue({'abc': _scan}),
              databaseProvider.overrideWith((ref) {
                final db = AppDatabase(NativeDatabase.memory());
                ref.onDispose(db.close);
                return db;
              }),
            ],
            child: const CekDuluApp(listenForShares: false),
          ),
        );
        router.go(route);
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }

        final problems = <String>[];
        final e = tester.takeException();
        if (e != null) problems.add('exception: $e');
        for (final (name, g) in [
          ('tap target', androidTapTargetGuideline),
          ('label', labeledTapTargetGuideline),
          ('contrast', textContrastGuideline),
        ]) {
          final r = await g.evaluate(tester);
          if (!r.passed) problems.add('$name: ${r.reason}');
        }
        semantics.dispose();
        expect(problems, isEmpty, reason: '${brightness.name} $route');
      });
    }
  }
}
