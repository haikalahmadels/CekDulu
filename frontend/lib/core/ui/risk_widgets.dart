import 'dart:math' as math;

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

/// Level icon for lists: the level's symbol on its soft colour. Decorative:
/// the row's text always names the level too.
class RiskIcon extends StatelessWidget {
  const RiskIcon(this.level, {super.key, this.size = 44});

  final RiskLevel level;
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = context.risk.of(level);
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: p.container, shape: BoxShape.circle),
        child: Icon(p.icon, color: p.accent, size: size * .58),
      ),
    );
  }
}

/// Title-case level for the result card ("Bahaya"); lists keep [levelLabel].
String levelTitle(EntityVerdict v) => switch (v.level) {
  RiskLevel.danger => 'Bahaya',
  RiskLevel.caution => 'Waspada',
  RiskLevel.safe when v.confidence == Confidence.low =>
    'Belum ditemukan tanda bahaya',
  RiskLevel.safe => 'Aman',
};

/// Result-card gradient (top-left, bottom-right) and its text colour. Every
/// text colour keeps 4.5:1 on both stops (test/theme_contrast_test.dart);
/// amber takes dark text because white on amber fails.
const heroColors = <RiskLevel, (Color, Color, Color)>{
  RiskLevel.danger: (Color(0xFFD93025), Color(0xFFA50E0E), Colors.white),
  RiskLevel.caution: (Color(0xFFFFC94D), Color(0xFFF29D00), Color(0xFF3D2900)),
  RiskLevel.safe: (Color(0xFF0E8549), Color(0xFF0B6B36), Colors.white),
};

/// Top card of the result screen (DESIGN §7.1): gradient card with a score
/// gauge, from the Bank Digital mockup. Read as one sentence by TalkBack.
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
    final (from, to, fg) = heroColors[verdict.level]!;
    final t = Theme.of(context).textTheme;
    final confidence = confidenceLabel(verdict.confidence);
    // At large text the gauge moves under the title so neither is squeezed.
    final stacked = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final title = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Hasil pemeriksaan',
          style: t.bodySmall!.copyWith(color: fg, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 4),
        Text(
          levelTitle(verdict),
          style: t.headlineSmall!.copyWith(
            color: fg,
            // One word at 28; "Belum ditemukan tanda bahaya" took four lines.
            fontSize: levelTitle(verdict).contains(' ') ? 22 : 28,
            fontWeight: FontWeight.w800,
            height: 1.1,
          ),
        ),
      ],
    );
    final gauge = _ScoreGauge(score: verdict.score, color: fg);

    return Semantics(
      container: true,
      label:
          '${levelLabel(verdict)}, skor ${verdict.score} dari 100. $decision '
          '$subject. Keyakinan $confidence.',
      excludeSemantics: true,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [from, to],
          ),
          borderRadius: BorderRadius.circular(26),
          boxShadow: [
            BoxShadow(
              color: to.withValues(alpha: .18),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Stack(
          children: [
            // Soft light disc, decoration only.
            Positioned(
              right: -90,
              top: -110,
              child: Container(
                width: 260,
                height: 260,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: .10),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (stacked) ...[
                    title,
                    const SizedBox(height: 12),
                    gauge,
                  ] else
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: title),
                        const SizedBox(width: 12),
                        gauge,
                      ],
                    ),
                  const SizedBox(height: 14),
                  Text(
                    decision,
                    style: t.bodyLarge!.copyWith(
                      color: fg,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: fg.withValues(alpha: .12),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      alignment: WrapAlignment.spaceBetween,
                      children: [
                        Text(
                          subject,
                          style: t.bodyMedium!.copyWith(
                            color: fg,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'Keyakinan $confidence',
                          style: t.bodyMedium!.copyWith(color: fg),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Half-circle score meter of the result card.
class _ScoreGauge extends StatelessWidget {
  const _ScoreGauge({required this.score, required this.color});

  final int score;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return SizedBox(
      width: 132,
      height: 76,
      child: CustomPaint(
        painter: _GaugePainter(score.clamp(0, 100) / 100, color),
        // Text stays inside the arc; FittedBox shrinks it at large text.
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 26, 24, 0),
          child: FittedBox(
            alignment: Alignment.bottomCenter,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$score',
                  style: t.headlineSmall!.copyWith(
                    color: color,
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                    height: 1,
                  ),
                ),
                Text(
                  'skor risiko',
                  style: t.bodySmall!.copyWith(color: color, fontSize: 13),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GaugePainter extends CustomPainter {
  _GaugePainter(this.value, this.color);

  final double value;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 11.0;
    final r = size.width / 2 - stroke / 2;
    final rect = Rect.fromCircle(
      center: Offset(size.width / 2, size.width / 2),
      radius: r,
    );
    Paint arc(Color c) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      rect,
      math.pi,
      math.pi,
      false,
      arc(color.withValues(alpha: .25)),
    );
    if (value > 0) {
      canvas.drawArc(rect, math.pi, math.pi * value, false, arc(color));
    }
  }

  @override
  bool shouldRepaint(_GaugePainter old) =>
      old.value != value || old.color != color;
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
