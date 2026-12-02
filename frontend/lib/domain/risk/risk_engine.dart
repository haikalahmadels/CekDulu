import 'dart:math';

import '../entities/rules_pack.dart';
import '../entities/verdict.dart';

/// Weighted-rule scoring (PRD §7.2, ARCHITECTURE §8.3). Pure and deterministic.
class RiskEngine {
  const RiskEngine(this.pack);

  final RulesPack pack;

  EntityVerdict evaluate(
    Entity entity,
    List<Signal> signals, {
    bool onlineChecked = false,
    List<String> failedSources = const [],
    bool minimalData = false,
    Set<String> comboContext = const {},
  }) {
    // The same code from device and server counts once, at its best confidence.
    final unique = <String, Signal>{};
    for (final s in signals) {
      final seen = unique[s.code];
      if (seen == null || s.confidence > seen.confidence) unique[s.code] = s;
    }

    final scored = <ScoredSignal>[];
    for (final s in unique.values) {
      final rule = pack.signals[s.code];
      if (rule == null) continue; // no active rule → ignored
      scored.add(
        ScoredSignal(
          signal: s,
          title: rule.title,
          explanation: rule.explanation,
          technicalNote: rule.technicalNote,
          weight: rule.weight,
          override: rule.override,
          // A signal may narrow its modus (e.g. "resi" → courier lure).
          modus: (s.evidence['modus'] as List?)?.cast<String>() ?? rule.modus,
        ),
      );
    }

    // comboContext: codes found elsewhere in the same message (cross-entity
    // combos, PRD §7.4). A combo still needs at least one code of its own here.
    final own = {for (final s in scored) s.signal.code};
    final codes = {...own, ...comboContext};
    for (final c in pack.combos) {
      if (c.allOf.every((group) => group.any(codes.contains)) &&
          c.allOf.any((group) => group.any(own.contains))) {
        scored.add(
          ScoredSignal(
            signal: Signal(c.code),
            title: c.title,
            explanation: c.explanation,
            technicalNote:
                'Kombinasi: ${c.allOf.map((g) => g.join(' / ')).join(' + ')}',
            weight: c.weight,
            override: false,
            modus: c.modus,
          ),
        );
      }
    }

    // noisy-OR over non-override signals.
    var keep = 1.0;
    for (final s in scored) {
      if (!s.override) keep *= 1 - s.contribution;
    }
    var score = (100 * (1 - keep)).round();
    if (scored.any((s) => s.override)) score = max(pack.overrideMin, score);

    final level = score >= pack.danger
        ? RiskLevel.danger
        : score >= pack.caution
        ? RiskLevel.caution
        : RiskLevel.safe;

    final confidence = minimalData
        ? Confidence.low
        : (!onlineChecked || failedSources.isNotEmpty)
        ? Confidence.medium
        : Confidence.high;

    scored.sort((a, b) {
      if (a.override != b.override) return a.override ? -1 : 1;
      return b.contribution.compareTo(a.contribution);
    });

    final modusWeight = <String, double>{};
    for (final s in scored) {
      for (final m in s.modus) {
        modusWeight[m] = (modusWeight[m] ?? 0) + s.contribution;
      }
    }
    final modus = modusWeight.keys.toList()
      ..sort((a, b) => modusWeight[b]!.compareTo(modusWeight[a]!));

    return EntityVerdict(
      entity: entity,
      score: score,
      level: level,
      confidence: confidence,
      signals: scored,
      modusCodes: modus.take(2).toList(),
      failedSources: failedSources,
    );
  }
}
