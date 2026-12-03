import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';

/// Riverpod 3 retries failed providers up to 10 times and stays "loading"
/// meanwhile, so screens spin with stale data and never show the error.
/// Our screens offer their own "Coba lagi" instead.
Duration? noRetry(int retryCount, Object error) => null;

void main() {
  runApp(const ProviderScope(retry: noRetry, child: CekDuluApp()));
}
