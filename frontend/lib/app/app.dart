import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/platform/platform_channels.dart';
import '../core/rules/rules_providers.dart';
import '../core/telemetry/telemetry.dart';
import '../domain/entities/scan_input.dart';
import '../features/guardian/application/guardian_notifier.dart';
import '../features/guardian/application/push_service.dart';
import '../features/history/data/history_repository.dart';
import '../features/settings/application/settings_controller.dart';
import 'router.dart';
import 'theme/app_theme.dart';

class CekDuluApp extends ConsumerStatefulWidget {
  const CekDuluApp({super.key, this.listenForShares = true});

  /// Off in widget tests, which have no platform side or server.
  final bool listenForShares;

  @override
  ConsumerState<CekDuluApp> createState() => _CekDuluAppState();
}

class _CekDuluAppState extends ConsumerState<CekDuluApp> {
  @override
  void initState() {
    super.initState();
    if (!widget.listenForShares) return;
    ref.read(
      rulesSyncProvider,
    ); // PRD §7.6: fetch newer rules in the background
    ref.read(historyRepositoryProvider).purgeOld(); // PRD F-11 AC4: retention
    ref.read(guardianNotifierProvider).flushOutbox(); // alerts made offline
    ref.read(telemetryProvider).flush(); // PRD F-17 AC6, batched
    // Guardian push (API.md §15); a no-op until Firebase is configured.
    ref
        .read(pushServiceProvider)
        .start(open: (r) => r == '/guardian' ? router.go(r) : router.push(r));
    _firstRunThenShares();
  }

  /// S-02/S-03 once (until the statistics choice is made), then PRD F-01: a
  /// share opens the check right away, cold or warm start. Onboarding goes
  /// first so a share that started the app lands on top of it, not under it.
  Future<void> _firstRunThenShares() async {
    final s = await ref.read(settingsProvider.future);
    if (!s.statsNoticeSeen) router.go('/onboarding');
    final input = await IntakeChannel.initial();
    if (input != null) _open(input);
    IntakeChannel.listen(_open);
  }

  void _open(ScanInput input) => router.push('/scan', extra: input);

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider).value;
    final scale = settings?.textScale ?? 1.0;
    return MaterialApp.router(
      title: 'CekDulu',
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: settings?.themeMode ?? ThemeMode.system,
      // The app is Indonesian only (PRD NFR-A6); Material's own texts follow.
      locale: const Locale('id'),
      supportedLocales: const [Locale('id')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      routerConfig: router,
      // DESIGN §6.2: the app's text size multiplies the system's.
      builder: (context, child) {
        final media = MediaQuery.of(context);
        return MediaQuery(
          data: media.copyWith(
            textScaler: TextScaler.linear(media.textScaler.scale(1) * scale),
          ),
          child: child!,
        );
      },
    );
  }
}
