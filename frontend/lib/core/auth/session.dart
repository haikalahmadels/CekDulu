import 'dart:convert';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// The bearer token and device id for API calls. Stored in Android Keystore
/// via flutter_secure_storage, never in plain prefs (NFR-S1, ARCHITECTURE §10.6).
class Session {
  Session([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  String? token;
  String? deviceId;

  Future<void> load() async {
    token = await _storage.read(key: 'token');
    deviceId = await _storage.read(key: 'device_id');
    if (deviceId == null) {
      final r = Random.secure();
      deviceId = base64Url.encode(List.generate(18, (_) => r.nextInt(256)));
      await _storage.write(key: 'device_id', value: deviceId);
    }
  }

  Future<void> save(String token, String userJson) async {
    this.token = token;
    await _storage.write(key: 'token', value: token);
    await _storage.write(key: 'user', value: userJson);
  }

  Future<String?> cachedUserJson() => _storage.read(key: 'user');

  Future<void> clear() async {
    token = null;
    await _storage.delete(key: 'token');
    await _storage.delete(key: 'user');
  }
}

final sessionProvider = Provider<Session>((ref) => Session());
