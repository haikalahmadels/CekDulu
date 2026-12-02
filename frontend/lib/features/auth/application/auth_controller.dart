import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/session.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_error.dart';
import '../../../domain/entities/app_user.dart';
import '../data/auth_api.dart';

final authApiProvider = Provider<AuthApi>(
  (ref) => AuthApi(ref.watch(dioProvider)),
);

/// The signed-in user, or null for a guest. Checks work without an account;
/// reporting, disputes and guardian mode need one (PRD F-12 AC2).
final authProvider = AsyncNotifierProvider<AuthController, AppUser?>(
  AuthController.new,
);

class AuthController extends AsyncNotifier<AppUser?> {
  Session get _session => ref.read(sessionProvider);
  AuthApi get _api => ref.read(authApiProvider);

  @override
  Future<AppUser?> build() async {
    ref.read(unauthorizedHandlerProvider).onUnauthorized = signOutLocally;
    await _session.load();
    if (_session.token == null) return null;
    final cached = await _session.cachedUserJson();
    _refresh(); // fresh profile in the background; the cached one works offline
    return cached == null
        ? null
        : AppUser.fromJson(jsonDecode(cached) as Map<String, dynamic>);
  }

  Future<void> _refresh() async {
    try {
      final user = await _api.me();
      await _session.save(_session.token!, jsonEncode(user.toJson()));
      state = AsyncData(user);
    } on ApiError catch (e) {
      if (e.code == 'UNAUTHENTICATED') await signOutLocally();
    }
  }

  Future<void> login(String email, String password) async {
    final (token, user) = await _api.login(email.trim(), password);
    await _signedIn(token, user);
  }

  Future<void> register({
    required String name,
    required String email,
    required String password,
    String? contactPhone,
  }) async {
    final (token, user) = await _api.register(
      name: name.trim(),
      email: email.trim(),
      password: password,
      contactPhone: contactPhone,
    );
    await _signedIn(token, user);
  }

  Future<void> logout() async {
    try {
      await _api.logout();
    } on ApiError {
      // Offline: forget the token locally anyway.
    }
    await signOutLocally();
  }

  Future<void> deleteAccount(String password) async {
    await _api.deleteAccount(password);
    await signOutLocally();
  }

  Future<void> signOutLocally() async {
    await _session.clear();
    state = const AsyncData(null);
  }

  Future<void> _signedIn(String token, AppUser user) async {
    await _session.save(token, jsonEncode(user.toJson()));
    state = AsyncData(user);
  }
}
