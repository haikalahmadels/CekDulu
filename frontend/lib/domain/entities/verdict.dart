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

  Map<String, Object?> toJson() => {
    'type': type.name,
    'value': value,
    'details': details,
  };

  factory Entity.fromJson(Map<String, dynamic> j) => Entity(
    EntityType.values.byName(j['type'] as String),
    j['value'] as String,
    details: Map<String, Object?>.from((j['details'] as Map?) ?? const {}),
  );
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

  Map<String, Object?> toJson() => {
    'code': code,
    'confidence': confidence,
    'evidence': evidence,
    'source': source.name,
  };

  factory Signal.fromJson(Map<String, dynamic> j) => Signal(
    j['code'] as String,
    confidence: (j['confidence'] as num).toDouble(),
    evidence: Map<String, Object?>.from((j['evidence'] as Map?) ?? const {}),
    source: SignalSource.values.byName(j['source'] as String),
  );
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

  Map<String, Object?> toJson() => {
    'signal': signal.toJson(),
    'title': title,
    'explanation': explanation,
    'technical_note': technicalNote,
    'weight': weight,
    'override': override,
    'modus': modus,
  };

  factory ScoredSignal.fromJson(Map<String, dynamic> j) => ScoredSignal(
    signal: Signal.fromJson(j['signal'] as Map<String, dynamic>),
    title: j['title'] as String,
    explanation: j['explanation'] as String,
    technicalNote: j['technical_note'] as String,
    weight: (j['weight'] as num).toDouble(),
    override: j['override'] as bool,
    modus: (j['modus'] as List).cast<String>(),
  );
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

  Map<String, Object?> toJson() => {
    'entity': entity.toJson(),
    'score': score,
    'level': level.name,
    'confidence': confidence.name,
    'signals': [for (final s in signals) s.toJson()],
    'modus_codes': modusCodes,
    'failed_sources': failedSources,
  };

  factory EntityVerdict.fromJson(Map<String, dynamic> j) => EntityVerdict(
    entity: Entity.fromJson(j['entity'] as Map<String, dynamic>),
    score: j['score'] as int,
    level: RiskLevel.values.byName(j['level'] as String),
    confidence: Confidence.values.byName(j['confidence'] as String),
    signals: [
      for (final s in j['signals'] as List)
        ScoredSignal.fromJson(s as Map<String, dynamic>),
    ],
    modusCodes: (j['modus_codes'] as List).cast<String>(),
    failedSources: (j['failed_sources'] as List).cast<String>(),
  );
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

  /// Stored as scan_history.verdict_json (ERD §7.1) to reopen results offline.
  Map<String, Object?> toJson() => {
    'id': id,
    'overall': overall.toJson(),
    'entities': [for (final e in entities) e.toJson()],
    'rules_version': rulesVersion,
    'created_at': createdAt.toUtc().toIso8601String(),
  };

  factory ScanVerdict.fromJson(Map<String, dynamic> j) => ScanVerdict(
    id: j['id'] as String,
    overall: EntityVerdict.fromJson(j['overall'] as Map<String, dynamic>),
    entities: [
      for (final e in j['entities'] as List)
        EntityVerdict.fromJson(e as Map<String, dynamic>),
    ],
    rulesVersion: j['rules_version'] as String,
    createdAt: DateTime.parse(j['created_at'] as String).toLocal(),
  );
}
