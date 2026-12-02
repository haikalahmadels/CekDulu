import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../history/data/history_repository.dart';

/// App settings stored in app_settings (ERD §7.5, PRD F-17).
class AppSettingsState {
  const AppSettingsState({
    this.textScale = 1.0,
    this.retentionDays = 90,
    this.offlineOnly = false,
  });

  /// DESIGN §6.2: 1.0 normal, 1.15 large, 1.3 extra large (times the system scale).
  final double textScale;
  final int retentionDays;

  /// PRD F-17 AC5: never contact the server for checks.
  final bool offlineOnly;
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
  );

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
}
