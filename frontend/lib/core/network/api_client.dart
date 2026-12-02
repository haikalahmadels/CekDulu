import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/session.dart';
import '../config/env.dart';
import 'signals_api.dart';

/// Set by the auth layer; called when the server rejects the saved token.
class UnauthorizedHandler {
  void Function()? onUnauthorized;
}

final unauthorizedHandlerProvider = Provider<UnauthorizedHandler>(
  (ref) => UnauthorizedHandler(),
);

final dioProvider = Provider<Dio>((ref) {
  final session = ref.watch(sessionProvider);
  final unauthorized = ref.watch(unauthorizedHandlerProvider);
  final dio = Dio(
    BaseOptions(
      baseUrl: Env.apiBaseUrl,
      connectTimeout: const Duration(seconds: 5),
      receiveTimeout: const Duration(seconds: 8),
      headers: {'Accept': 'application/json'},
    ),
  );
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        if (session.token != null) {
          options.headers['Authorization'] = 'Bearer ${session.token}';
        }
        if (session.deviceId != null) {
          options.headers['X-Device-Id'] = session.deviceId;
        }
        handler.next(options);
      },
      onError: (e, handler) {
        if (e.response?.statusCode == 401 && session.token != null) {
          unauthorized.onUnauthorized?.call();
        }
        handler.next(e);
      },
    ),
  );
  return dio;
});

final signalsApiProvider = Provider<SignalsApi>(
  (ref) => SignalsApi(ref.watch(dioProvider)),
);
