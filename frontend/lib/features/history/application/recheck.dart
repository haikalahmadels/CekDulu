import '../../../domain/entities/identifier.dart';
import '../../../domain/entities/rules_pack.dart';
import '../../../domain/entities/scan_input.dart';
import '../../../domain/entities/verdict.dart';
import '../../../domain/extraction/found_entity.dart';

/// Rebuilds what was checked so it can be checked again (PRD F-11 AC3).
/// Null for APKs: the file is deleted after its check (F-01 AC5).
ScanInput? recheckInput(ScanVerdict v, RulesPack pack) {
  final parts = v.entities.map((e) => e.entity).toList();
  if (parts.any((e) => e.type == EntityType.apk)) return null;
  final message = parts.where((e) => e.type == EntityType.text).firstOrNull;
  final found = <FoundEntity>[
    for (final e in parts)
      ?switch (e.type) {
        EntityType.url => FoundLink(e.value),
        EntityType.lenderName => FoundLender(e.value),
        EntityType.phone ||
        EntityType.bankAccount ||
        EntityType.ewallet => FoundIdentifier(
          IdentifierRef(
            e.type,
            e.value,
            institution: e.value.contains(':')
                ? pack.institution(e.value.split(':').first)
                : null,
          ),
        ),
        _ => null,
      },
  ];
  return ReviewedInput(message?.value ?? '', found);
}
