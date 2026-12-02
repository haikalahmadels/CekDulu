import 'package:go_router/go_router.dart';

import '../domain/entities/scan_input.dart';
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
      path: '/settings/about',
      builder: (context, state) => const AboutScreen(),
    ),
  ],
);
