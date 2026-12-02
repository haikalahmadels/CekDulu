/// Output of the Kotlin `ApkInspector` (ARCHITECTURE §6.5).
class ApkComponent {
  const ApkComponent(this.name, this.permission);

  final String name;
  final String? permission;
}

class ApkReport {
  const ApkReport({
    required this.parseable,
    required this.originalName,
    required this.sizeBytes,
    required this.sha256,
    this.packageName,
    this.label,
    this.versionName,
    this.minSdk,
    this.targetSdk,
    this.permissions = const [],
    this.services = const [],
    this.receivers = const [],
  });

  final bool parseable;
  final String originalName;
  final int sizeBytes;
  final String sha256;
  final String? packageName;
  final String? label;
  final String? versionName;
  final int? minSdk;
  final int? targetSdk;
  final List<String> permissions;
  final List<ApkComponent> services;
  final List<ApkComponent> receivers;

  factory ApkReport.fromMap(Map<Object?, Object?> m) {
    List<ApkComponent> components(Object? v) => [
      for (final c in (v as List?) ?? const [])
        ApkComponent((c as Map)['name'] as String, c['permission'] as String?),
    ];
    return ApkReport(
      parseable: m['parseable'] as bool,
      originalName: m['originalName'] as String,
      sizeBytes: m['sizeBytes'] as int,
      sha256: m['sha256'] as String,
      packageName: m['packageName'] as String?,
      label: m['label'] as String?,
      versionName: m['versionName'] as String?,
      minSdk: m['minSdk'] as int?,
      targetSdk: m['targetSdk'] as int?,
      permissions: [
        for (final p in (m['permissions'] as List?) ?? const []) p as String,
      ],
      services: components(m['services']),
      receivers: components(m['receivers']),
    );
  }
}
