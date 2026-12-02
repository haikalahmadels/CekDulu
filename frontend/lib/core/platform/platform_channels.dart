import 'package:flutter/services.dart';

import '../../domain/entities/apk_report.dart';
import '../../domain/entities/scan_input.dart';

/// MethodChannel `cekdulu/apk` (ARCHITECTURE §6.5).
abstract final class ApkInspectorChannel {
  static const _channel = MethodChannel('cekdulu/apk');

  static Future<ApkReport> inspect(String path, String originalName) async {
    final raw = await _channel.invokeMapMethod<Object?, Object?>('inspect', {
      'path': path,
      'originalName': originalName,
    });
    return ApkReport.fromMap(raw!);
  }
}

/// MethodChannel `cekdulu/intake`: shares and "Open with" (ARCHITECTURE §6.4).
abstract final class IntakeChannel {
  static const _channel = MethodChannel('cekdulu/intake');

  /// What launched the app (cold start), if anything.
  static Future<ScanInput?> initial() async =>
      _parse(await _channel.invokeMethod<Object?>('initial'));

  /// Shares that arrive while the app is open (warm start).
  static void listen(void Function(ScanInput input) onShared) {
    _channel.setMethodCallHandler((call) async {
      if (call.method != 'shared') return;
      final input = _parse(call.arguments);
      if (input != null) onShared(input);
    });
  }

  static ScanInput? _parse(Object? raw) {
    if (raw is! Map) return null;
    final files = [
      for (final f in (raw['files'] as List?) ?? const []) f as Map,
    ];
    return switch (raw['kind']) {
      'text' => MessageInput(raw['text'] as String),
      'apk' => ApkInput(
        files.first['path'] as String,
        files.first['name'] as String,
      ),
      'images' => ImagesInput([for (final f in files) f['path'] as String]),
      'error' => const UnreadableInput(),
      _ => const UnsupportedInput(),
    };
  }
}
