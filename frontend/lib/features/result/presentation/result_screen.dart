import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/rules/rules_providers.dart';
import '../../../core/ui/risk_widgets.dart';
import '../../../domain/entities/verdict.dart';
import 'result_copy.dart';

/// S-15: result of a single-entity check.
class ResultScreen extends ConsumerStatefulWidget {
  const ResultScreen({super.key, required this.id});

  final String id;

  @override
  ConsumerState<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends ConsumerState<ResultScreen> {
  @override
  void initState() {
    super.initState();
    final level = ref.read(verdictStoreProvider)[widget.id]?.overall.level;
    if (level == RiskLevel.danger) HapticFeedback.heavyImpact();
    if (level == RiskLevel.safe) HapticFeedback.lightImpact();
  }

  @override
  Widget build(BuildContext context) {
    final scan = ref.watch(verdictStoreProvider)[widget.id];
    final pack = ref.watch(rulesPackProvider).value;
    final t = Theme.of(context).textTheme;

    if (scan == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Hasil Pemeriksaan')),
        body: const Padding(
          padding: EdgeInsets.all(20),
          child: Text('Hasil ini sudah tidak tersedia. Silakan periksa ulang.'),
        ),
      );
    }

    final v = scan.overall;
    final modus = [for (final code in v.modusCodes) ?pack?.modus[code]];
    final details = v.entity.details.entries.where((e) => e.value != null);

    return Scaffold(
      appBar: AppBar(title: const Text('Hasil Pemeriksaan')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            RiskHeroCard(verdict: v, decision: decisionSentence(v)),
            if (v.failedSources.isNotEmpty ||
                v.confidence != Confidence.high) ...[
              const SizedBox(height: 12),
              Text(
                'Hasil ini memakai pemeriksaan di HP Anda saja.',
                style: t.bodySmall!.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: 24),
            Text('Yang perlu Anda lakukan', style: t.titleMedium),
            const SizedBox(height: 8),
            for (final (i, step) in apkSteps(v.level).indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text('${i + 1}. $step', style: t.bodyMedium),
              ),
            if (v.level == RiskLevel.danger) ...[
              const SizedBox(height: 12),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: RiskPalette.danger.accent,
                  side: BorderSide(color: RiskPalette.danger.accent),
                ),
                onPressed: () => context.push('/result/${widget.id}/emergency'),
                child: const Text('Saya sudah telanjur menginstal'),
              ),
            ],
            if (v.signals.isNotEmpty) ...[
              const SizedBox(height: 24),
              Text(
                '${v.level == RiskLevel.safe ? 'Catatan' : 'Kenapa ${v.level == RiskLevel.danger ? 'berbahaya' : 'mencurigakan'}'}? '
                '(${v.signals.length} temuan)',
                style: t.titleMedium,
              ),
              const SizedBox(height: 8),
              Card(
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    for (final (i, s) in v.signals.indexed) ...[
                      if (i > 0) const Divider(height: 1),
                      FindingTile(signal: s),
                    ],
                  ],
                ),
              ),
            ],
            if (modus.isNotEmpty) ...[
              const SizedBox(height: 24),
              Text('Modus yang mirip', style: t.titleMedium),
              const SizedBox(height: 8),
              for (final m in modus)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    child: ListTile(
                      leading: const Icon(Icons.mail_rounded),
                      title: Text(m.title),
                      subtitle: Text(m.summary),
                    ),
                  ),
                ),
            ],
            if (details.isNotEmpty) ...[
              const SizedBox(height: 16),
              Card(
                clipBehavior: Clip.antiAlias,
                child: ExpansionTile(
                  title: const Text('Detail teknis'),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  expandedCrossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final e in details)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: SelectableText(
                          '${e.key}\n${e.value}',
                          style: t.bodySmall,
                        ),
                      ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 24),
            Text(
              'Hasil ini adalah indikasi dari pemeriksaan otomatis, bukan kepastian.',
              style: t.bodySmall!.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => context.go('/'),
              child: const Text('Selesai'),
            ),
          ],
        ),
      ),
    );
  }
}
