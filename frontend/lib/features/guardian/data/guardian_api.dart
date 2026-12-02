import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_error.dart';
import '../../auth/application/auth_controller.dart';

/// API.md §13 GuardianLink, as seen by the signed-in side.
class GuardianLink {
  const GuardianLink({
    required this.id,
    required this.status,
    required this.isGuardian,
    required this.name,
    this.phone,
  });

  final int id;
  final String status;

  /// True when the signed-in user is the guardian on this link.
  final bool isGuardian;
  final String name;

  /// Only for a guardian of an active link.
  final String? phone;

  factory GuardianLink.fromJson(Map<String, dynamic> j) {
    final other = j['counterpart'] as Map<String, dynamic>;
    return GuardianLink(
      id: j['id'] as int,
      status: j['status'] as String,
      isGuardian: j['role'] == 'guardian',
      name: other['name'] as String,
      phone: other['contact_phone'] as String?,
    );
  }
}

class GuardianOverview {
  const GuardianOverview({
    required this.threshold,
    required this.pausedUntil,
    required this.myGuardians,
    required this.pendingApprovals,
    required this.lookingAfter,
    required this.unreadAlerts,
    required this.maxGuardians,
  });

  /// 'danger' or 'caution'.
  final String threshold;
  final DateTime? pausedUntil;
  final List<GuardianLink> myGuardians;
  final List<GuardianLink> pendingApprovals;

  /// Active and waiting links where I am the guardian.
  final List<GuardianLink> lookingAfter;
  final int unreadAlerts;
  final int maxGuardians;

  factory GuardianOverview.fromJson(Map<String, dynamic> j) {
    final p = j['as_protected'] as Map<String, dynamic>;
    final g = j['as_guardian'] as Map<String, dynamic>;
    List<GuardianLink> links(Object? l) => [
      for (final x in l! as List)
        GuardianLink.fromJson(x as Map<String, dynamic>),
    ];
    return GuardianOverview(
      threshold: p['alert_threshold'] as String,
      pausedUntil: p['paused_until'] == null
          ? null
          : DateTime.parse(p['paused_until'] as String).toLocal(),
      myGuardians: links(p['links']),
      pendingApprovals: links(p['pending_approvals']),
      lookingAfter: links(g['links']),
      unreadAlerts: g['unread_alert_count'] as int,
      maxGuardians: (j['limits'] as Map)['max_guardians'] as int,
    );
  }
}

class GuardianAlertItem {
  const GuardianAlertItem({
    required this.id,
    required this.name,
    required this.phone,
    required this.level,
    required this.message,
    required this.modus,
    required this.occurredAt,
    required this.read,
  });

  final int id;
  final String name;
  final String? phone;
  final String level;
  final String message;
  final List<String> modus;
  final DateTime occurredAt;
  final bool read;

  factory GuardianAlertItem.fromJson(Map<String, dynamic> j) {
    final p = j['protected_user'] as Map<String, dynamic>;
    return GuardianAlertItem(
      id: j['id'] as int,
      name: p['name'] as String,
      phone: p['contact_phone'] as String?,
      level: j['level'] as String,
      message: j['message'] as String,
      modus: [
        for (final m in j['modus'] as List) (m as Map)['title'] as String,
      ],
      occurredAt: DateTime.parse(j['occurred_at'] as String).toLocal(),
      read: j['read_at'] != null,
    );
  }
}

/// Every method throws [ApiError].
class GuardianApi {
  const GuardianApi(this._dio);

  final Dio _dio;

  Future<GuardianOverview> overview() => _call(() async {
    final r = await _dio.get<Map<String, dynamic>>('/guardian/overview');
    return GuardianOverview.fromJson(r.data!['data'] as Map<String, dynamic>);
  });

  Future<void> settings({
    String? threshold,
    DateTime? pausedUntil,
    bool resume = false,
  }) => _call(
    () => _dio.patch(
      '/guardian/settings',
      data: {
        'alert_threshold': ?threshold,
        if (pausedUntil != null)
          'paused_until': pausedUntil.toUtc().toIso8601String(),
        if (resume) 'paused_until': null,
      },
    ),
  );

  /// The 6-digit code and when it expires.
  Future<(int, String, DateTime)> invite() => _call(() async {
    final r = await _dio.post<Map<String, dynamic>>('/guardian/invites');
    final d = r.data!['data'] as Map<String, dynamic>;
    return (
      d['id'] as int,
      d['code'] as String,
      DateTime.parse(d['expires_at'] as String).toLocal(),
    );
  });

  Future<void> cancelInvite(int id) =>
      _call(() => _dio.delete('/guardian/invites/$id'));

  Future<GuardianLink> redeem(String code) => _call(() async {
    final r = await _dio.post<Map<String, dynamic>>(
      '/guardian/invites/redeem',
      data: {'code': code},
    );
    return GuardianLink.fromJson(r.data!['data'] as Map<String, dynamic>);
  });

  Future<void> approve(int linkId) =>
      _call(() => _dio.post('/guardian/links/$linkId/approve'));

  Future<void> decline(int linkId) =>
      _call(() => _dio.post('/guardian/links/$linkId/decline'));

  Future<void> revoke(int linkId) =>
      _call(() => _dio.delete('/guardian/links/$linkId'));

  /// True when at least one guardian was told.
  Future<bool> sendAlert(Map<String, dynamic> payload) => _call(() async {
    final r = await _dio.post<Map<String, dynamic>>(
      '/guardian/alerts',
      data: payload,
    );
    return (r.data!['data'] as Map)['dispatched'] == true;
  });

  Future<List<GuardianAlertItem>> alerts() => _call(() async {
    final r = await _dio.get<Map<String, dynamic>>(
      '/guardian/alerts',
      queryParameters: {'per_page': 50},
    );
    return [
      for (final j in r.data!['data'] as List)
        GuardianAlertItem.fromJson(j as Map<String, dynamic>),
    ];
  });

  Future<void> markRead(int alertId) =>
      _call(() => _dio.post('/guardian/alerts/$alertId/read'));

  Future<T> _call<T>(Future<T> Function() f) async {
    try {
      return await f();
    } catch (e) {
      throw ApiError.from(e);
    }
  }
}

final guardianApiProvider = Provider<GuardianApi>(
  (ref) => GuardianApi(ref.watch(dioProvider)),
);

/// Null when signed out. Also the polling fallback when push is unavailable.
final guardianOverviewProvider = FutureProvider<GuardianOverview?>((ref) async {
  final user = await ref.watch(authProvider.future);
  if (user == null) return null;
  return ref.read(guardianApiProvider).overview();
});
