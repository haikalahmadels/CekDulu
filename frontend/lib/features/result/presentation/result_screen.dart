import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/rules/rules_providers.dart';
import '../../../core/ui/risk_widgets.dart';
import '../../../domain/entities/identifier.dart';
import '../../../domain/entities/rules_pack.dart';
import '../../../domain/entities/verdict.dart';
import '../../auth/presentation/login_gate.dart';
import '../../guardian/application/guardian_notifier.dart';
import '../../history/application/recheck.dart';
import '../../history/data/history_repository.dart';
import 'result_copy.dart';

/// S-15 (single entity) and S-16 (message with several parts).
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
    final loading = ref.watch(verdictProvider(widget.id));
    final scan = loading.value;
    final pack = ref.watch(rulesPackProvider).value;
    final t = Theme.of(context).textTheme;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;

    if (scan == null && loading.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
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
    final multi = scan.entities.length > 1;
    final message = scan.entities
        .where((e) => e.entity.type == EntityType.text)
        .firstOrNull;
    final modus = [for (final code in v.modusCodes) ?pack?.modus[code]];
    final isApk = v.entity.type == EntityType.apk;
    final again = pack == null ? null : recheckInput(scan, pack);

    return Scaffold(
      appBar: AppBar(title: const Text('Hasil Pemeriksaan')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            RiskHeroCard(
              verdict: v,
              decision: decisionSentence(v),
              subject: multi
                  ? partsSummary(scan.entities)
                  : subjectOf(v.entity),
            ),
            // DESIGN §4.6: the person is always told when guardians are.
            FutureBuilder(
              future: ref.read(guardianNotifierProvider).told[scan.id],
              builder: (context, told) => told.data == true
                  ? const Padding(
                      padding: EdgeInsets.only(top: 12),
                      child: PrivacyNote(
                        'Pendamping Anda sudah diberi tahu jenis dan tingkat risikonya, tanpa isi pesan atau nomor.',
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
            if (v.confidence != Confidence.high) ...[
              const SizedBox(height: 12),
              Text(
                v.failedSources.isEmpty
                    ? 'Hasil ini memakai pemeriksaan di HP Anda.'
                    : 'Server CekDulu tidak bisa dihubungi atau belum lengkap. Hasil ini sebagian besar memakai pemeriksaan di HP Anda.',
                style: t.bodySmall!.copyWith(color: muted),
              ),
            ],
            const SizedBox(height: 24),
            Text('Yang perlu Anda lakukan', style: t.titleMedium),
            const SizedBox(height: 8),
            for (final (i, step) in nextSteps(v.entity.type, v.level).indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text('${i + 1}. $step', style: t.bodyMedium),
              ),
            if (v.level == RiskLevel.danger) ...[
              const SizedBox(height: 12),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: context.risk.danger.accent,
                  side: BorderSide(color: context.risk.danger.accent),
                ),
                onPressed: () => context.push(
                  '/result/${widget.id}/emergency',
                  extra: switch (v.entity.type) {
                    EntityType.apk => 0,
                    EntityType.phone ||
                    EntityType.bankAccount ||
                    EntityType.ewallet => 2,
                    _ => 1,
                  },
                ),
                child: Text(
                  isApk
                      ? 'Saya sudah telanjur menginstal'
                      : 'Saya sudah telanjur…',
                ),
              ),
            ],
            if (multi) ...[
              const SizedBox(height: 24),
              Text('Rincian per bagian', style: t.titleMedium),
              const SizedBox(height: 8),
              for (final e in scan.entities)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _EntityCard(verdict: e),
                ),
            ] else ...[
              _ExternalChecks(v.entity),
              _NumberActions(v.entity),
              _Findings(v),
              _Details(v.entity),
            ],
            if (message != null &&
                message.signals.any(
                  (s) => s.signal.evidence['start'] != null,
                )) ...[
              const SizedBox(height: 24),
              Text('Bagian pesan yang mencurigakan', style: t.titleMedium),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: _HighlightedText(message),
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
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => context.push('/modus/${m.code}'),
                    ),
                  ),
                ),
            ],
            const SizedBox(height: 24),
            Text(
              'Hasil ini adalah indikasi dari pemeriksaan otomatis, bukan kepastian.',
              style: t.bodySmall!.copyWith(color: muted),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              icon: const Icon(Icons.picture_as_pdf_rounded),
              label: const Text('Buat bukti PDF'),
              onPressed: () => context.push('/evidence/${scan.id}'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              icon: const Icon(Icons.share_rounded),
              label: const Text('Bagikan hasil'),
              onPressed: () => SharePlus.instance.share(
                ShareParams(text: shareText(scan, pack)),
              ),
            ),
            if (again != null) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Periksa ulang'),
                onPressed: () => context.push('/scan', extra: again),
              ),
            ],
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

class _Findings extends StatelessWidget {
  const _Findings(this.v);

  final EntityVerdict v;

  @override
  Widget build(BuildContext context) {
    if (v.signals.isEmpty) return const SizedBox.shrink();
    final title = switch (v.level) {
      RiskLevel.danger => 'Kenapa berbahaya?',
      RiskLevel.caution => 'Kenapa mencurigakan?',
      RiskLevel.safe => 'Catatan',
    };
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '$title (${v.signals.length} temuan)',
            style: Theme.of(context).textTheme.titleMedium,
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
      ),
    );
  }
}

/// "Cek juga di …" shortcuts for numbers (PRD F-05 AC5): copy the number,
/// open the official site in the browser. Works offline too.
class _ExternalChecks extends ConsumerWidget {
  const _ExternalChecks(this.entity);

  final Entity entity;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final apiType = switch (entity.type) {
      EntityType.phone => 'phone',
      EntityType.bankAccount => 'bank_account',
      EntityType.ewallet => 'ewallet',
      _ => null,
    };
    final channels = [
      for (final c
          in ref.watch(rulesPackProvider).value?.reportChannels ??
              const <ReportChannel>[])
        if (c.appliesTo.contains(apiType)) c,
    ];
    if (channels.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Cek juga di tempat lain',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          for (final c in channels)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: OutlinedButton.icon(
                icon: const Icon(Icons.open_in_new_rounded),
                label: Text(c.name),
                onPressed: () async {
                  await Clipboard.setData(
                    ClipboardData(text: plainNumber(entity)),
                  );
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Nomor sudah disalin, tinggal tempel.'),
                      ),
                    );
                  }
                  await launchUrl(
                    Uri.parse(c.url),
                    mode: LaunchMode.externalApplication,
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

/// Report this number (PRD F-13) or, if it was reported, dispute it.
class _NumberActions extends ConsumerWidget {
  const _NumberActions(this.entity);

  final Entity entity;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pack = ref.watch(rulesPackProvider).value;
    final isNumber =
        entity.type == EntityType.phone ||
        entity.type == EntityType.bankAccount ||
        entity.type == EntityType.ewallet;
    if (!isNumber || pack == null) return const SizedBox.shrink();
    final code = entity.value.contains(':')
        ? entity.value.split(':').first
        : null;
    final id = IdentifierRef(
      entity.type,
      entity.value,
      institution: code == null ? null : pack.institution(code),
    );
    final reported = const {
      'reported',
      'verified',
    }.contains(entity.details['_status']);

    Future<void> open(String route, String reason) async {
      if (await ensureSignedIn(context, ref, reason: reason) &&
          context.mounted) {
        context.push(route, extra: id);
      }
    }

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OutlinedButton.icon(
            icon: const Icon(Icons.flag_rounded),
            label: const Text('Laporkan nomor ini'),
            onPressed: () => open(
              '/report/new',
              'Untuk melapor, Anda perlu akun agar laporan tidak disalahgunakan.',
            ),
          ),
          if (reported)
            TextButton(
              onPressed: () => open(
                '/dispute/new',
                'Untuk mengajukan sanggahan, Anda perlu akun.',
              ),
              child: const Text('Ini nomor saya? Ajukan sanggahan'),
            ),
        ],
      ),
    );
  }
}

class _Details extends StatelessWidget {
  const _Details(this.entity);

  final Entity entity;

  @override
  Widget build(BuildContext context) {
    final details = entity.details.entries.where(
      (e) => e.value != null && !e.key.startsWith('_'),
    );
    if (details.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Card(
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
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// DESIGN §7 `EntityResultCard`: one part of a message, expandable to its findings.
class _EntityCard extends StatelessWidget {
  const _EntityCard({required this.verdict});

  final EntityVerdict verdict;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            RiskBadge(verdict: verdict),
            const SizedBox(height: 6),
            Text(entityTypeLabel(verdict.entity.type), style: t.bodySmall),
            Text(
              subjectOf(verdict.entity),
              style: t.bodyMedium!.copyWith(fontWeight: FontWeight.w600),
            ),
            if (verdict.signals.isNotEmpty)
              Text(verdict.signals.first.title, style: t.bodySmall),
          ],
        ),
        childrenPadding: const EdgeInsets.fromLTRB(0, 0, 0, 8),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _ExternalChecks(verdict.entity),
                _NumberActions(verdict.entity),
              ],
            ),
          ),
          for (final s in verdict.signals) FindingTile(signal: s),
          if (verdict.signals.isEmpty)
            const ListTile(title: Text('Tidak ada temuan.')),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _Details(verdict.entity),
          ),
        ],
      ),
    );
  }
}

/// The original message with trigger phrases marked (PRD F-08 AC3).
class _HighlightedText extends StatelessWidget {
  const _HighlightedText(this.message);

  final EntityVerdict message;

  @override
  Widget build(BuildContext context) {
    final text = message.entity.value;
    final ranges = [
      for (final s in message.signals)
        if (s.signal.evidence['start'] case final int start)
          (start, s.signal.evidence['end'] as int),
    ]..sort((a, b) => a.$1.compareTo(b.$1));

    final base = Theme.of(context).textTheme.bodyMedium!;
    final mark = base.copyWith(
      backgroundColor: context.risk.caution.container,
      color: context.risk.caution.onContainer,
      fontWeight: FontWeight.w700,
      decoration: TextDecoration.underline, // not colour alone (NFR-A4)
    );
    final spans = <TextSpan>[];
    var at = 0;
    for (final (start, end) in ranges) {
      if (start < at) continue; // overlapping match already marked
      spans
        ..add(TextSpan(text: text.substring(at, start)))
        ..add(TextSpan(text: text.substring(start, end), style: mark));
      at = end;
    }
    spans.add(TextSpan(text: text.substring(at)));
    return SelectableText.rich(TextSpan(style: base, children: spans));
  }
}
