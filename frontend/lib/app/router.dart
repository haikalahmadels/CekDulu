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
import '../features/settings/presentation/about_screen.dart';

// shortcut: plain routes; StatefulShellRoute with the 4 tabs (DESIGN §2.1)
// arrives once Riwayat/Pendamping/Lainnya exist (M4–M6).
final router = GoRouter(
  routes: [
    GoRoute(path: '/', builder: (context, state) => const HomeScreen()),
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
    GoRoute(path: '/more', builder: (context, state) => const MoreScreen()),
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
