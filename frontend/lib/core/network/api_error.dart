import 'package:dio/dio.dart';

/// The API error envelope (API.md §3.2) or a connection problem, as something
/// the UI can show directly.
class ApiError implements Exception {
  const ApiError(
    this.code,
    this.message, {
    this.fields = const {},
    this.details = const {},
  });

  /// e.g. VALIDATION_FAILED, ACCOUNT_TOO_NEW, NETWORK
  final String code;
  final String message;
  final Map<String, List<String>> fields;
  final Map<String, dynamic> details;

  String? field(String name) => fields[name]?.first;

  static ApiError from(Object e) {
    if (e is ApiError) return e;
    if (e is DioException) {
      final body = e.response?.data;
      if (body is Map && body['error'] is Map) {
        final err = body['error'] as Map;
        final details = Map<String, dynamic>.from(
          (err['details'] as Map?) ?? const {},
        );
        final fields = <String, List<String>>{
          for (final f in ((details['fields'] as Map?) ?? const {}).entries)
            f.key as String: [for (final m in f.value as List) m as String],
        };
        return ApiError(
          err['code'] as String,
          err['message'] as String,
          fields: fields,
          details: details,
        );
      }
      return const ApiError(
        'NETWORK',
        'Server CekDulu sedang tidak bisa dihubungi. Periksa internet Anda lalu coba lagi.',
      );
    }
    return const ApiError('UNKNOWN', 'Terjadi kesalahan. Coba lagi.');
  }

  @override
  String toString() => message;
}
