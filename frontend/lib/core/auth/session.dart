import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../util/uuid.dart';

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
    // Older installs stored base64 ids; the API checks X-Device-Id is a UUID.
    if (deviceId == null || !isUuidV4(deviceId!)) {
      deviceId = uuidV4();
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
