import 'package:cekdulu/domain/entities/app_user.dart';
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
        child: const MaterialApp(home: GuardianScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Nadia ingin menjadi pendamping Anda.'), findsOneWidget);
    expect(find.text('Setujui'), findsOneWidget);
  });
}
