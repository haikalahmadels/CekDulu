import 'identifier.dart';
import 'verdict.dart';

/// One item of `POST /signals/batch` (API.md §8).
class RemoteResult {
  const RemoteResult({
    required this.status,
    required this.signals,
    this.info = const {},
  });

  /// ok | partial | failed | timeout | invalid
  final String status;
  final List<Signal> signals;

  /// url_info / hash_info as sent by the server.
  final Map<String, Object?> info;

  bool get usable =>
      status == 'ok' || status == 'partial' || status == 'invalid';
}

/// Asks the server for signals; null when the server cannot be reached.
typedef FetchSignals = Future<Map<String, RemoteResult>?> Function({
  List<(String ref, String url)> urls,
  List<(String ref, String sha256)> apkHashes,
  List<(String ref, IdentifierRef id)> identifiers,
});
