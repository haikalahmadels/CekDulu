import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../domain/entities/identifier.dart';
import '../../domain/entities/remote_signals.dart';
import '../../domain/entities/verdict.dart';

/// `POST /signals/batch` (API.md §8). Any network or server failure returns
/// null: the check then continues with on-device signals only (NFR-R2).
class SignalsApi {
  const SignalsApi(this._dio);

  final Dio _dio;

  Future<Map<String, RemoteResult>?> fetch({
    List<(String ref, String url)> urls = const [],
    List<(String ref, String sha256)> apkHashes = const [],
    List<(String ref, IdentifierRef id)> identifiers = const [],
  }) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        '/signals/batch',
        data: {
          if (urls.isNotEmpty)
            'urls': [
              for (final (r, u) in urls) {'ref': r, 'url': u},
            ],
          if (identifiers.isNotEmpty)
            'identifiers': [
              for (final (r, id) in identifiers)
                {
                  'ref': r,
                  'type': id.apiType,
                  'value': id.number,
                  if (id.institution != null)
                    'institution_code': id.institution!.code,
                },
            ],
          if (apkHashes.isNotEmpty)
            'apk_hashes': [
              for (final (r, h) in apkHashes) {'ref': r, 'sha256': h},
            ],
        },
        // The server spends up to 10 s per batch.
        options: Options(receiveTimeout: const Duration(seconds: 15)),
      );
      return {
        for (final item
            in (res.data!['data']['results'] as List)
                .cast<Map<String, dynamic>>())
          item['ref'] as String: RemoteResult(
            status: item['status'] as String,
            signals: [
              for (final s
                  in (item['signals'] as List).cast<Map<String, dynamic>>())
                Signal(
                  s['code'] as String,
                  confidence: (s['confidence'] as num).toDouble(),
                  evidence: Map<String, Object?>.from(
                    (s['evidence'] as Map?) ?? const {},
                  ),
                  source: SignalSource.server,
                ),
            ],
            info: Map<String, Object?>.from(
              (item['url_info'] ??
                      item['hash_info'] ??
                      item['identifier_info'] ??
                      const {})
                  as Map,
            ),
          ),
      };
    } catch (e) {
      // Offline, timeout, error status or a malformed reply: same outcome.
      debugPrint('signals/batch unavailable: $e');
      return null;
    }
  }
}
