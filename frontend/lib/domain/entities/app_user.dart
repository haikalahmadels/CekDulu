/// API.md §9 objek User (the parts the app uses).
class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    this.contactPhone,
    this.canReport = true,
    this.canReportAt,
  });

  final int id;
  final String name;
  final String email;
  final String? contactPhone;
  final bool canReport;

  /// When a new account may start reporting (PRD F-13 AC2).
  final DateTime? canReportAt;

  factory AppUser.fromJson(Map<String, dynamic> j) => AppUser(
    id: j['id'] as int,
    name: j['name'] as String,
    email: j['email'] as String,
    contactPhone: j['contact_phone'] as String?,
    canReport: (j['can_report'] as bool?) ?? true,
    canReportAt: j['can_report_at'] == null
        ? null
        : DateTime.parse(j['can_report_at'] as String),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'contact_phone': contactPhone,
    'can_report': canReport,
    'can_report_at': canReportAt?.toIso8601String(),
  };
}
