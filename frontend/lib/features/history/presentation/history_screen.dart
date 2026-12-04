import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/storage/app_database.dart';
import '../../../core/ui/format.dart';
import '../../../core/ui/risk_widgets.dart';
import '../../../domain/entities/verdict.dart';
import '../data/history_repository.dart';
import '../../../core/ui/kit.dart';

typedef _Filter = ({RiskLevel? level, EntityType? type, String query});

final _historyProvider = FutureProvider.autoDispose
    .family<List<HistoryRow>, _Filter>(
      (ref, f) => ref
          .watch(historyRepositoryProvider)
          .list(level: f.level, type: f.type, query: f.query),
    );

/// S-20 Riwayat (PRD F-11): stored on this phone only.
class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  RiskLevel? _level;
  EntityType? _type;
  String _query = '';

  static const _levels = {
    RiskLevel.danger: 'Bahaya',
    RiskLevel.caution: 'Waspada',
    RiskLevel.safe: 'Aman',
  };
  static const _types = {
    EntityType.apk: 'APK',
    EntityType.url: 'Link',
    EntityType.text: 'Pesan',
    EntityType.phone: 'Nomor HP',
    EntityType.bankAccount: 'Rekening',
    EntityType.lenderName: 'Pinjol',
  };

  _Filter get _filter => (level: _level, type: _type, query: _query);

  Future<bool> _confirm(String title, String body, String action) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: Text(body),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal'),
            ),
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: context.risk.danger.accent,
              ),
              onPressed: () => Navigator.pop(context, true),
              child: Text(action),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> _pickType() async {
    final picked = await showModalBottomSheet<(EntityType?,)>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
          child: RadioGroup<EntityType?>(
            groupValue: _type,
            onChanged: (v) => Navigator.pop(context, (v,)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Text(
                    'Tampilkan jenis',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                const RadioListTile<EntityType?>(
                  value: null,
                  title: Text('Semua jenis'),
                ),
                for (final e in _types.entries)
                  RadioListTile<EntityType?>(
                    value: e.key,
                    title: Text(e.value),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    // A record so "Semua jenis" (null) is told apart from closing the sheet.
    if (picked != null) setState(() => _type = picked.$1);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final rows = ref.watch(_historyProvider(_filter));
    return Scaffold(
      appBar: AppBar(
        title: const Text('Riwayat'),
        actions: [
          IconButton(
            tooltip: 'Hapus semua riwayat',
            icon: const Icon(Icons.delete_sweep_rounded),
            onPressed: () async {
              if (!await _confirm(
                'Hapus semua riwayat?',
                'Semua hasil pemeriksaan di HP ini dihapus.',
                'Hapus semua',
              )) {
                return;
              }
              await ref.read(historyRepositoryProvider).clear();
              ref.invalidate(_historyProvider);
            },
          ),
        ],
      ),
      body: ListView(
        padding: kPagePadding,
        children: [
          // Type filter sits in the search field (rarely used); the level,
          // used most, is one full-width segmented row that never wraps.
          TextField(
            decoration: InputDecoration(
              labelText: 'Cari',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: IconButton(
                tooltip: 'Filter jenis',
                onPressed: _pickType,
                icon: Badge(
                  isLabelVisible: _type != null,
                  smallSize: 8,
                  child: const Icon(Icons.tune_rounded),
                ),
              ),
            ),
            onChanged: (v) => setState(() => _query = v),
          ),
          const SizedBox(height: 12),
          SegmentedButton<RiskLevel?>(
            showSelectedIcon: false,
            segments: [
              const ButtonSegment(value: null, label: Text('Semua')),
              for (final e in _levels.entries)
                ButtonSegment(value: e.key, label: Text(e.value)),
            ],
            selected: {_level},
            onSelectionChanged: (v) => setState(() => _level = v.first),
          ),
          if (_type != null) ...[
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: InputChip(
                label: Text('Jenis: ${_types[_type]}'),
                onPressed: _pickType,
                onDeleted: () => setState(() => _type = null),
                deleteButtonTooltipMessage: 'Hapus filter jenis',
              ),
            ),
          ],
          const SizedBox(height: 12),
          ...rows.when(
            loading: () => [const Center(child: CircularProgressIndicator())],
            error: (e, _) => [Text('Riwayat tidak bisa dibuka: $e')],
            data: (items) => items.isEmpty
                ? [
                    const SizedBox(height: 24),
                    Text(
                      _level == null && _type == null && _query.isEmpty
                          ? 'Belum ada pemeriksaan. Hasil pemeriksaan Anda tersimpan di HP ini.'
                          : 'Tidak ada yang cocok dengan filter.',
                      style: t.bodyLarge,
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () => context.go('/'),
                      child: const Text('Mulai periksa'),
                    ),
                  ]
                : [
                    for (final r in items)
                      Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: RiskIcon(RiskLevel.values.byName(r.level)),
                          title: Text(
                            r.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            '${_levels[RiskLevel.values.byName(r.level)]} · ${r.score}/100 · '
                            '${formatDateTime(DateTime.fromMillisecondsSinceEpoch(r.createdAt, isUtc: true))}',
                          ),
                          onTap: () => context.push('/result/${r.id}'),
                          trailing: IconButton(
                            tooltip: 'Hapus dari riwayat',
                            icon: const Icon(Icons.delete_outline_rounded),
                            onPressed: () async {
                              if (!await _confirm(
                                'Hapus dari riwayat?',
                                r.title,
                                'Hapus',
                              )) {
                                return;
                              }
                              await ref
                                  .read(historyRepositoryProvider)
                                  .delete(r.id);
                              ref.invalidate(_historyProvider);
                            },
                          ),
                        ),
                      ),
                  ],
          ),
        ],
      ),
    );
  }
}
