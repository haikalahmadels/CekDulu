import 'package:cekdulu/app/theme/app_theme.dart';
import 'package:cekdulu/core/network/api_error.dart';
import 'package:cekdulu/domain/entities/app_user.dart';
import 'package:cekdulu/main.dart';
import 'package:cekdulu/features/auth/application/auth_controller.dart';
import 'package:cekdulu/features/guardian/data/guardian_api.dart';
import 'package:cekdulu/features/guardian/presentation/guardian_screens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _SignedIn extends AuthController {
  @override
  Future<AppUser?> build() async =>
      const AppUser(id: 2, name: 'Sri', email: 'sri@cekdulu.test');
}

void main() {
  testWidgets('shows the approval card for a pending guardian request', (
    tester,
  ) async {
    const o = GuardianOverview(
      threshold: 'danger',
      pausedUntil: null,
      myGuardians: [],
      pendingApprovals: [
        GuardianLink(
          id: 1,
          status: 'pending_approval',
          isGuardian: false,
          name: 'Nadia',
        ),
      ],
      lookingAfter: [],
      unreadAlerts: 0,
      maxGuardians: 3,
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(_SignedIn.new),
          guardianOverviewProvider.overrideWith((ref) async => o),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const GuardianScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Nadia ingin menjadi pendamping Anda.'), findsOneWidget);
    expect(find.text('Setujui'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a failed overview shows the error, not an endless spinner', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        retry: noRetry,
        overrides: [
          authProvider.overrideWith(_SignedIn.new),
          guardianOverviewProvider.overrideWith(
            (ref) async =>
                throw const ApiError('NETWORK', 'Server tidak terjangkau.'),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const GuardianScreen(),
        ),
      ),
    );
    // Within a second: auto-retry would keep the spinner for ~40 seconds.
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Server tidak terjangkau.'), findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);
  });
}
