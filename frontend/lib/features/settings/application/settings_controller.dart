import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../history/data/history_repository.dart';

import 'package:flutter/material.dart';

/// App settings stored in app_settings (ERD §7.5, PRD F-17).
class AppSettingsState {
  const AppSettingsState({
    this.textScale = 1.0,
    this.retentionDays = 90,
    this.offlineOnly = false,
    this.shareStats = true,
    this.statsNoticeSeen = true,
    this.themeMode = ThemeMode.system,
  });

  /// DESIGN §6.2: 1.0 normal, 1.15 large, 1.3 extra large (times the system scale).
  final double textScale;
  final int retentionDays;

  /// PRD F-17 AC5: never contact the server for checks.
  final bool offlineOnly;

  /// PRD F-17 AC6: anonymous counts for the admin dashboard, on by default.
  final bool shareStats;

  /// The first-start explanation of [shareStats] was dismissed.
  final bool statsNoticeSeen;

  /// Light, dark, or follow the phone (Lainnya → Tema).
  final ThemeMode themeMode;
}

final settingsProvider =
    AsyncNotifierProvider<SettingsController, AppSettingsState>(
      SettingsController.new,
    );

class SettingsController extends AsyncNotifier<AppSettingsState> {
  HistoryRepository get _repo => ref.read(historyRepositoryProvider);

  @override
  Future<AppSettingsState> build() async => AppSettingsState(
    textScale: double.tryParse(await _repo.setting('text_scale') ?? '') ?? 1.0,
    retentionDays: await _repo.retentionDays(),
    offlineOnly: await _repo.setting('offline_only') == 'true',
    shareStats: await _repo.setting('share_stats') != 'false',
    statsNoticeSeen: await _repo.setting('stats_notice_seen') == 'true',
    themeMode:
        ThemeMode.values.asNameMap()[await _repo.setting('theme_mode')] ??
        ThemeMode.system,
  );

  Future<void> setThemeMode(ThemeMode m) async {
    await _repo.setSetting('theme_mode', m.name);
    ref.invalidateSelf();
  }

  Future<void> setTextScale(double v) async {
    await _repo.setSetting('text_scale', '$v');
    ref.invalidateSelf();
  }

  Future<void> setRetention(int days) async {
    await _repo.setSetting('history_retention_days', '$days');
    await _repo.purgeOld();
    ref.invalidateSelf();
  }

  Future<void> setOfflineOnly(bool v) async {
    await _repo.setSetting('offline_only', '$v');
    ref.invalidateSelf();
  }

  Future<void> setShareStats(bool v) async {
    await _repo.setSetting('share_stats', '$v');
    await _repo.setSetting('stats_notice_seen', 'true');
    ref.invalidateSelf();
  }
}
