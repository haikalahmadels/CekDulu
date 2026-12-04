import 'dart:io';

import 'package:integration_test/integration_test_driver_extended.dart';

/// Saves the tour's screenshots to SCREENSHOT_DIR (default: build/tour).
Future<void> main() => integrationDriver(
  onScreenshot: (name, bytes, [args]) async {
    final dir = Platform.environment['SCREENSHOT_DIR'] ?? 'build/tour';
    final f = File('$dir/$name.png');
    await f.create(recursive: true);
    await f.writeAsBytes(bytes);
    return true;
  },
);
