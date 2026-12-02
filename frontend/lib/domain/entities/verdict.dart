/// Domain model of a check (ARCHITECTURE §8.2). Pure Dart.
enum EntityType { apk, url, phone, bankAccount, ewallet, lenderName, text }

enum SignalSource { local, server }

enum RiskLevel { safe, caution, danger }

enum Confidence { low, medium, high }

class Entity {
  const Entity(this.type, this.value, {this.details = const {}});

  final EntityType type;

  /// Display subject: file name, domain, or (masked) number.
  final String value;

  /// Technical facts shown under "Detail teknis" (label → value).
  final Map<String, Object?> details;
}

class Signal {
  const Signal(
    this.code, {
    this.confidence = 1,
    this.evidence = const {},
    this.source = SignalSource.local,
  });

  final String code;
  final double confidence;
  final Map<String, Object?> evidence;
  final SignalSource source;
}

/// A signal joined with its rule, ready to show.
class ScoredSignal {
  const ScoredSignal({
    required this.signal,
    required this.title,
    required this.explanation,
    required this.technicalNote,
    required this.weight,
    required this.override,
    required this.modus,
  });

  final Signal signal;
  final String title;
  final String explanation;
  final String technicalNote;
  final double weight;
  final bool override;
  final List<String> modus;

  double get contribution => weight * signal.confidence;
}

class EntityVerdict {
  const EntityVerdict({
    required this.entity,
    required this.score,
    required this.level,
    required this.confidence,
    required this.signals,
    required this.modusCodes,
    this.failedSources = const [],
  });

  final Entity entity;
  final int score;
  final RiskLevel level;
  final Confidence confidence;
  final List<ScoredSignal> signals;
  final List<String> modusCodes;
  final List<String> failedSources;
}

class ScanVerdict {
  const ScanVerdict({
    required this.id,
    required this.overall,
    required this.entities,
    required this.rulesVersion,
    required this.createdAt,
  });

  final String id;
  final EntityVerdict overall;
  final List<EntityVerdict> entities;
  final String rulesVersion;
  final DateTime createdAt;
}
