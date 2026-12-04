import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../domain/entities/verdict.dart';

String levelLabel(EntityVerdict v) => switch (v.level) {
  RiskLevel.danger => 'BAHAYA',
  RiskLevel.caution => 'WASPADA',
  RiskLevel.safe when v.confidence == Confidence.low =>
    'BELUM DITEMUKAN TANDA BAHAYA',
  RiskLevel.safe => 'AMAN',
};

String confidenceLabel(Confidence c) => switch (c) {
  Confidence.high => 'Tinggi',
  Confidence.medium => 'Sedang',
  Confidence.low => 'Rendah',
};

/// Top card of the result screen (DESIGN §7.1). Read as one sentence by TalkBack.
class RiskHeroCard extends StatelessWidget {
  const RiskHeroCard({
    super.key,
    required this.verdict,
    required this.decision,
    required this.subject,
  });

  final EntityVerdict verdict;
  final String decision;
  final String subject;

  @override
  Widget build(BuildContext context) {
    final p = context.risk.of(verdict.level);
    final t = Theme.of(context).textTheme;
    final label = levelLabel(verdict);
    final confidence = confidenceLabel(verdict.confidence);

    return Semantics(
      container: true,
      label:
          '$label, skor ${verdict.score} dari 100. $decision '
          '$subject. Keyakinan $confidence.',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: p.container,
          border: Border.all(color: p.accent),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Wrap: at large text the score drops below instead of
            // squeezing the level word into "BAH / AYA".
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(p.icon, size: 40, color: p.accent),
                    const SizedBox(width: 12),
                    Flexible(
                      child: Text(
                        label,
                        style: t.headlineSmall!.copyWith(color: p.onContainer),
                      ),
                    ),
                  ],
                ),
                Text(
                  '${verdict.score}/100',
                  style: t.labelLarge!.copyWith(color: p.onContainer),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(decision, style: t.bodyLarge!.copyWith(color: p.onContainer)),
            const SizedBox(height: 12),
            Text(
              subject,
              style: t.bodyMedium!.copyWith(
                color: p.onContainer,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Keyakinan: $confidence',
              style: t.bodyMedium!.copyWith(color: p.onContainer),
            ),
          ],
        ),
      ),
    );
  }
}

/// One finding; tap opens the technical detail sheet (DESIGN S-17).
class FindingTile extends StatelessWidget {
  const FindingTile({super.key, required this.signal});

  final ScoredSignal signal;

  @override
  Widget build(BuildContext context) {
    final strong = signal.override || signal.contribution >= 0.5;
    final dot = strong
        ? context.risk.danger.accent
        : signal.contribution >= 0.25
        ? context.risk.caution.accent
        : context.risk.unknown.accent;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Icon(Icons.circle, size: 12, color: dot),
      minLeadingWidth: 12,
      title: Text(signal.title),
      subtitle: Text(signal.explanation),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: () => showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        isScrollControlled: true,
        builder: (context) => _FindingSheet(signal: signal),
      ),
    );
  }
}

class _FindingSheet extends StatelessWidget {
  const _FindingSheet({required this.signal});

  final ScoredSignal signal;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final evidence = signal.signal.evidence.entries.where(
      (e) => e.key != 'modus',
    );
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(signal.title, style: t.titleLarge),
            const SizedBox(height: 8),
            Text(signal.explanation, style: t.bodyLarge),
            const SizedBox(height: 24),
            Text('Detail teknis', style: t.titleMedium),
            const SizedBox(height: 8),
            SelectableText(signal.technicalNote, style: t.bodyMedium),
            for (final e in evidence)
              SelectableText('${e.key}: ${e.value}', style: t.bodySmall),
            const SizedBox(height: 8),
            Text(
              'Kode: ${signal.signal.code} · bobot ${signal.override ? 'penentu' : signal.weight}',
              style: t.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class PrivacyNote extends StatelessWidget {
  const PrivacyNote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.lock_rounded, size: 20, color: color),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodySmall!
                .copyWith(color: color),
          ),
        ),
      ],
    );
  }
}

/// Small level label for lists (DESIGN §7 `RiskBadge`): icon + text, never colour alone.
class RiskBadge extends StatelessWidget {
  const RiskBadge({super.key, required this.verdict});

  final EntityVerdict verdict;

  @override
  Widget build(BuildContext context) {
    final p = context.risk.of(verdict.level);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: p.container,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(p.icon, size: 18, color: p.accent),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              '${levelLabel(verdict)} · ${verdict.score}',
              style: Theme.of(context).textTheme.labelLarge!
                  .copyWith(color: p.onContainer),
            ),
          ),
        ],
      ),
    );
  }
}
