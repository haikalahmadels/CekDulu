// On-device design tour: opens every screen in light and dark (and a few at
// the app's largest text size) and saves a screenshot of each.
// Run: flutter drive --driver=test_driver/integration_test.dart \
//        --target=integration_test/design_tour_test.dart -d <device>
// Uses an in-memory database and sample data. Note: flutter drive uninstalls
// the app first, which wipes its data (history, login) on the phone.
import 'package:cekdulu/app/app.dart';
import 'package:cekdulu/app/router.dart';
import 'package:cekdulu/core/rules/rules_providers.dart';
import 'package:cekdulu/core/storage/app_database.dart';
import 'package:cekdulu/domain/entities/app_user.dart';
import 'package:cekdulu/domain/entities/scan_input.dart';
import 'package:cekdulu/domain/entities/verdict.dart';
import 'package:cekdulu/domain/extraction/found_entity.dart';
import 'package:cekdulu/features/auth/application/auth_controller.dart';
import 'package:cekdulu/features/guardian/data/guardian_api.dart';
import 'package:cekdulu/features/history/data/history_repository.dart';
import 'package:cekdulu/features/settings/application/settings_controller.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

class _SignedIn extends AuthController {
  @override
  Future<AppUser?> build() async =>
      const AppUser(id: 2, name: 'Sri Wahyuni', email: 'sri@cekdulu.test');
}

class _Settings extends SettingsController {
  _Settings(this.mode, this.scale);
  final ThemeMode mode;
  final double scale;
  @override
  Future<AppSettingsState> build() async =>
      AppSettingsState(themeMode: mode, textScale: scale);
}

const _overview = GuardianOverview(
  threshold: 'danger',
  pausedUntil: null,
  myGuardians: [
    GuardianLink(id: 3, status: 'active', isGuardian: false, name: 'Dimas Pratama'),
  ],
  pendingApprovals: [
    GuardianLink(id: 1, status: 'pending_approval', isGuardian: false, name: 'Nadia'),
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
  unreadAlerts: 1,
  maxGuardians: 3,
);

ScanVerdict _scan(String id, RiskLevel l, int score, Confidence c, Entity e) =>
    ScanVerdict(
      id: id,
      overall: EntityVerdict(
        entity: e,
        score: score,
        level: l,
        confidence: c,
        signals: const [
          ScoredSignal(
            signal: Signal('COMBO_OTP_STEALER'),
            title: 'Pola pencuri kode OTP',
            explanation: 'Bisa membaca SMS sekaligus mengendalikan layar.',
            technicalNote: 'RECEIVE_SMS + BIND_ACCESSIBILITY_SERVICE',
            weight: .85,
            override: false,
            modus: [],
          ),
        ],
        modusCodes: const ['MOD_APK_UNDANGAN'],
      ),
      entities: const [],
      rulesVersion: 'tour',
      createdAt: DateTime(2026, 12, 4, 10, 12),
    );

final _scans = [
  _scan('d', RiskLevel.danger, 92, Confidence.high,
      const Entity(EntityType.apk, 'Undangan_Pernikahan.apk')),
  _scan('w', RiskLevel.caution, 58, Confidence.medium,
      const Entity(EntityType.url, 'promo-shopee-hemat.site')),
  _scan('s', RiskLevel.safe, 4, Confidence.low,
      const Entity(EntityType.phone, '+6281234567890')),
];

final _routes = <String, Object?>{
  '/': null,
  '/history': null,
  '/guardian': null,
  '/more': null,
  '/input/text': null,
  '/input/identifier': null,
  '/scan': const ApkInput('/nonexistent/Undangan_Pernikahan.apk', 'Undangan_Pernikahan.apk'),
  '/scan/review': (
    'DanaKilat cair 5 menit. Transfer ke BCA 1234567890',
    <FoundEntity>[const FoundLink('cair5menit.xyz'), const FoundLender('DanaKilat')],
  ),
  '/result/d': null,
  '/result/w': null,
  '/result/s': null,
  '/result/d/emergency': null,
  '/evidence/d': null,
  '/modus': null,
  '/modus/MOD_APK_UNDANGAN': null,
  '/report/new': null,
  '/dispute/new': null,
  '/cases': null,
  '/guardian/invite': null,
  '/guardian/join': null,
  '/guardian/alerts': null,
  '/auth/login': null,
  '/auth/register': null,
  '/auth/forgot': null,
  '/account': null,
  '/settings': null,
  '/settings/privacy': null,
  '/settings/about': null,
};

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }
  }

  Future<void> start(WidgetTester tester, ThemeMode mode, double scale) async {
    final db = AppDatabase(NativeDatabase.memory());
    final repo = HistoryRepository(db);
    for (final s in _scans) {
      await repo.save(s, inputType: 'share');
    }
    await tester.pumpWidget(
      // A new key per pass: re-pumping the same ProviderScope keeps the old
      // container, so theme and text size would not change.
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          authProvider.overrideWith(_SignedIn.new),
          settingsProvider.overrideWith(() => _Settings(mode, scale)),
          guardianOverviewProvider.overrideWith((ref) async => _overview),
          verdictStoreProvider.overrideWithValue({for (final s in _scans) s.id: s}),
          databaseProvider.overrideWith((ref) => db),
        ],
        child: const CekDuluApp(listenForShares: false),
      ),
    );
    await settle(tester);
  }

  Future<void> shot(String name) async {
    await binding.takeScreenshot(name);
  }

  testWidgets('design tour', (tester) async {
    await binding.convertFlutterSurfaceToImage();
    for (final (mode, tag) in [(ThemeMode.light, 'light'), (ThemeMode.dark, 'dark')]) {
      await start(tester, mode, 1.0);
      for (final MapEntry(key: route, value: extra) in _routes.entries) {
        router.go(route, extra: extra);
        await settle(tester);
        final name = route == '/' ? 'home' : route.substring(1).replaceAll('/', '_');
        await shot('${tag}_$name');
      }
      // Sheets that only open on a tap.
      router.go('/history');
      await settle(tester);
      await tester.tap(find.byTooltip('Filter jenis'));
      await settle(tester);
      await shot('${tag}_history_type_sheet');
      Navigator.of(tester.element(find.byType(BottomSheet))).pop();
      await settle(tester);
      router.go('/more');
      await settle(tester);
      await tester.tap(find.text('Tema'));
      await settle(tester);
      await shot('${tag}_more_theme_sheet');
      Navigator.of(tester.element(find.byType(BottomSheet))).pop();
      await settle(tester);
      router.go('/');
      await settle(tester);
    }
    // Largest in-app text size (1.3x on top of the phone's own size).
    await start(tester, ThemeMode.light, 1.3);
    for (final route in ['/', '/history', '/result/d', '/more', '/settings']) {
      router.go(route);
      await settle(tester);
      final name = route == '/' ? 'home' : route.substring(1).replaceAll('/', '_');
      await shot('large_$name');
    }
  });
}
