import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../domain/entities/identifier.dart';
import '../domain/entities/scan_input.dart';
import '../features/auth/presentation/account_screen.dart';
import '../features/auth/presentation/forgot_password_screen.dart';
import '../features/auth/presentation/login_screen.dart';
import '../features/auth/presentation/register_screen.dart';
import '../features/report/presentation/dispute_form_screen.dart';
import '../features/report/presentation/my_cases_screen.dart';
import '../features/report/presentation/report_form_screen.dart';
import '../features/settings/presentation/more_screen.dart';
import '../domain/extraction/found_entity.dart';
import '../features/home/presentation/identifier_input_screen.dart';
import '../features/ocr_review/presentation/ocr_review_screen.dart';
import '../features/home/presentation/home_screen.dart';
import '../features/home/presentation/text_input_screen.dart';
import '../features/result/presentation/emergency_screen.dart';
import '../features/result/presentation/result_screen.dart';
import '../features/scan/presentation/scan_screen.dart';
import '../features/evidence_pdf/presentation/evidence_screen.dart';
import '../features/guardian/data/guardian_api.dart';
import '../features/guardian/presentation/guardian_screens.dart';
import '../features/history/presentation/history_screen.dart';
import '../features/modus_library/presentation/modus_screens.dart';
import '../features/onboarding/presentation/onboarding_screens.dart';
import '../features/settings/presentation/about_screen.dart';
import '../features/settings/presentation/settings_screen.dart';

/// DESIGN §2.1: bottom tabs; checks and results open above them, full screen.
final router = GoRouter(
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => _TabsScaffold(shell: shell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(path: '/', builder: (context, state) => const HomeScreen()),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/history',
              builder: (context, state) => const HistoryScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/guardian',
              builder: (context, state) => const GuardianScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/more',
              builder: (context, state) => const MoreScreen(),
            ),
          ],
        ),
      ],
    ),
    GoRoute(
      path: '/onboarding',
      builder: (context, state) => const OnboardingScreen(),
    ),
    GoRoute(
      path: '/onboarding/privacy',
      builder: (context, state) => const PrivacyConsentScreen(),
    ),
    GoRoute(
      path: '/modus',
      builder: (context, state) => const ModusLibraryScreen(),
    ),
    GoRoute(
      path: '/modus/:code',
      builder: (context, state) =>
          ModusDetailScreen(code: state.pathParameters['code']!),
    ),
    GoRoute(
      path: '/evidence/:id',
      builder: (context, state) =>
          EvidenceScreen(scanId: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/guardian/invite',
      builder: (context, state) => const GuardianInviteScreen(),
    ),
    GoRoute(
      path: '/guardian/join',
      builder: (context, state) => const GuardianJoinScreen(),
    ),
    GoRoute(
      path: '/guardian/alerts',
      builder: (context, state) => const GuardianAlertsScreen(),
    ),
    GoRoute(
      path: '/settings',
      builder: (context, state) => const SettingsScreen(),
    ),
    GoRoute(
      path: '/settings/privacy',
      builder: (context, state) => const PrivacyScreen(),
    ),
    GoRoute(
      path: '/scan',
      builder: (context, state) => ScanScreen(
        input: (state.extra as ScanInput?) ?? const UnsupportedInput(),
      ),
    ),
    GoRoute(
      path: '/scan/review',
      builder: (context, state) {
        final (text, entities) = state.extra! as (String, List<FoundEntity>);
        return OcrReviewScreen(text: text, entities: entities);
      },
    ),
    GoRoute(
      path: '/result/:id',
      builder: (context, state) =>
          ResultScreen(id: state.pathParameters['id']!),
      routes: [
        GoRoute(
          path: 'emergency',
          builder: (context, state) =>
              EmergencyScreen(initialCase: (state.extra as int?) ?? 0),
        ),
      ],
    ),
    GoRoute(
      path: '/input/text',
      builder: (context, state) => const TextInputScreen(),
    ),
    GoRoute(
      path: '/input/identifier',
      builder: (context, state) => const IdentifierInputScreen(),
    ),
    GoRoute(
      path: '/auth/login',
      builder: (context, state) => const LoginScreen(),
    ),
    GoRoute(
      path: '/auth/register',
      builder: (context, state) => const RegisterScreen(),
    ),
    GoRoute(
      path: '/auth/forgot',
      builder: (context, state) => const ForgotPasswordScreen(),
    ),
    GoRoute(
      path: '/account',
      builder: (context, state) => const AccountScreen(),
    ),
    GoRoute(
      path: '/report/new',
      builder: (context, state) =>
          ReportFormScreen(initial: state.extra as IdentifierRef?),
    ),
    GoRoute(
      path: '/dispute/new',
      builder: (context, state) =>
          DisputeFormScreen(initial: state.extra as IdentifierRef?),
    ),
    GoRoute(
      path: '/cases',
      builder: (context, state) => MyCasesScreen(
        initialTab: int.tryParse(state.uri.queryParameters['tab'] ?? '') ?? 0,
      ),
    ),
    GoRoute(
      path: '/settings/about',
      builder: (context, state) => const AboutScreen(),
    ),
  ],
);

class _TabsScaffold extends ConsumerStatefulWidget {
  const _TabsScaffold({required this.shell});

  final StatefulNavigationShell shell;

  @override
  ConsumerState<_TabsScaffold> createState() => _TabsScaffoldState();
}

class _TabsScaffoldState extends ConsumerState<_TabsScaffold> {
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    // Polling fallback for guardian news while push is unavailable (API.md §15).
    _poll = Timer.periodic(
      const Duration(minutes: 5),
      (_) => ref.invalidate(guardianOverviewProvider),
    );
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shell = widget.shell;
    final o = ref.watch(guardianOverviewProvider).value;
    final news = (o?.unreadAlerts ?? 0) + (o?.pendingApprovals.length ?? 0);
    return Scaffold(
      body: shell,
      // Tab labels are capped at 1.15x: at 2x "Pendamping" broke into
      // "Pendampin/g" in a quarter of the width. Screen content still scales.
      bottomNavigationBar: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.15,
        child: NavigationBar(
          selectedIndex: shell.currentIndex,
          // Labels always visible, not icons alone (DESIGN §2.1).
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          onDestinationSelected: (i) {
            if (i == 2) ref.invalidate(guardianOverviewProvider);
            shell.goBranch(i, initialLocation: i == shell.currentIndex);
          },
          destinations: [
            const NavigationDestination(
              icon: Icon(Icons.shield_outlined),
              selectedIcon: Icon(Icons.shield_rounded),
              label: 'Periksa',
            ),
            const NavigationDestination(
              icon: Icon(Icons.history_rounded),
              label: 'Riwayat',
            ),
            NavigationDestination(
              icon: Badge(
                isLabelVisible: news > 0,
                label: Text('$news'),
                child: const Icon(Icons.family_restroom_rounded),
              ),
              label: 'Pendamping',
            ),
            const NavigationDestination(
              icon: Icon(Icons.menu_rounded),
              label: 'Lainnya',
            ),
          ],
        ),
      ),
    );
  }
}
