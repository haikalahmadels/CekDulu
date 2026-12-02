import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_error.dart';
import '../../../domain/entities/identifier.dart';

/// A report or dispute as listed to its author (API.md §11–12).
class CaseItem {
  const CaseItem({
    required this.uuid,
    required this.masked,
    required this.typeLabel,
    required this.status,
    required this.statusLabel,
    required this.text,
    required this.createdAt,
    this.modusTitle,
  });

  final String uuid;
  final String masked;
  final String typeLabel;
  final String status;
  final String statusLabel;

  /// Chronology (report) or reason (dispute).
  final String text;
  final DateTime createdAt;
  final String? modusTitle;

  factory CaseItem.fromJson(Map<String, dynamic> j) {
    final id = j['identifier'] as Map<String, dynamic>;
    final institution = (id['institution'] as Map?)?['short_name'] as String?;
    final type = switch (id['type']) {
      'bank_account' => 'Rekening ${institution ?? ''}'.trim(),
      'ewallet' => institution ?? 'E-wallet',
      _ => 'Nomor HP',
    };
    return CaseItem(
      uuid: j['uuid'] as String,
      masked: id['masked'] as String,
      typeLabel: type,
      status: j['status'] as String,
      statusLabel: j['status_label'] as String,
      text: (j['chronology'] ?? j['reason']) as String,
      createdAt: DateTime.parse(j['created_at'] as String),
      modusTitle: (j['modus'] as Map?)?['title'] as String?,
    );
  }
}

/// Every method throws [ApiError].
class ReportApi {
  const ReportApi(this._dio);

  final Dio _dio;

  Future<CaseItem> submitReport({
    required IdentifierRef id,
    required String modusCode,
    required String chronology,
    DateTime? incidentDate,
    List<String> evidence = const [],
    bool consent = false,
  }) => _post(
    '/reports',
    {
      ..._identifier(id),
      'modus_code': modusCode,
      'chronology': chronology,
      if (incidentDate != null)
        'incident_date':
            '${incidentDate.year}-${incidentDate.month.toString().padLeft(2, '0')}-${incidentDate.day.toString().padLeft(2, '0')}',
    },
    evidence,
    consent,
  );

  Future<CaseItem> submitDispute({
    required IdentifierRef id,
    required String reason,
    String? contactNote,
    List<String> evidence = const [],
    bool consent = false,
  }) => _post(
    '/disputes',
    {
      ..._identifier(id),
      'reason': reason,
      if (contactNote != null && contactNote.isNotEmpty)
        'contact_note': contactNote,
    },
    evidence,
    consent,
  );

  Future<List<CaseItem>> mine(String path) => _call(() async {
    final res = await _dio.get<Map<String, dynamic>>(
      path,
      queryParameters: {'per_page': 50},
    );
    return [
      for (final j in res.data!['data'] as List)
        CaseItem.fromJson(j as Map<String, dynamic>),
    ];
  });

  Future<void> withdrawReport(String uuid) =>
      _call(() => _dio.delete('/reports/$uuid'));

  Map<String, String> _identifier(IdentifierRef id) => {
    'identifier_type': id.apiType,
    'identifier_value': id.number,
    if (id.institution != null) 'institution_code': id.institution!.code,
  };

  Future<CaseItem> _post(
    String path,
    Map<String, String> fields,
    List<String> evidence,
    bool consent,
  ) => _call(() async {
    final form = FormData.fromMap({
      ...fields,
      if (evidence.isNotEmpty) 'evidence_consent': consent ? '1' : '0',
    });
    for (final p in evidence) {
      form.files.add(MapEntry('evidence[]', await MultipartFile.fromFile(p)));
    }
    final res = await _dio.post<Map<String, dynamic>>(
      path,
      data: form,
      options: Options(
        sendTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
      ),
    );
    return CaseItem.fromJson(res.data!['data'] as Map<String, dynamic>);
  });

  Future<T> _call<T>(Future<T> Function() run) async {
    try {
      return await run();
    } catch (e) {
      throw ApiError.from(e);
    }
  }
}

final reportApiProvider = Provider<ReportApi>(
  (ref) => ReportApi(ref.watch(dioProvider)),
);
