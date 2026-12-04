import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/storage/app_database.dart';
import '../../../domain/entities/verdict.dart';
import '../data/history_repository.dart';
import 'history_tile.dart';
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

  /// Removed rows still waiting for "Urungkan" to time out.
  final _pending = <String>{};

  static const _levels = historyLevelNames;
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
    final picked = await showOptionSheet<EntityType?>(
      context,
      title: 'Tampilkan jenis',
      current: _type,
      options: [
        (null, 'Semua jenis', null),
        for (final e in _types.entries) (e.key, e.value, null),
      ],
    );
    if (picked != null) setState(() => _type = picked.$1);
  }

  /// Hides the row at once and deletes it when the snackbar closes, unless
  /// the user taps "Urungkan" (no confirm dialog to get through).
  void _remove(HistoryRow r) {
    final repo = ref.read(historyRepositoryProvider);
    setState(() => _pending.add(r.id));
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    messenger
        .showSnackBar(
          SnackBar(
            content: const Text('Dihapus dari riwayat'),
            action: SnackBarAction(label: 'Urungkan', onPressed: () {}),
          ),
        )
        .closed
        .then((reason) async {
          if (reason == SnackBarClosedReason.action) {
            if (mounted) setState(() => _pending.remove(r.id));
            return;
          }
          await repo.delete(r.id);
          if (mounted) {
            _pending.remove(r.id);
            ref.invalidate(_historyProvider);
          }
        });
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final large = MediaQuery.textScalerOf(context).scale(1) > 1.2;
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
          // Four segments break at large text ("Waspad/a"); a dropdown keeps
          // every label whole there.
          if (large)
            DropdownButtonFormField<RiskLevel?>(
              initialValue: _level,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Tingkat risiko'),
              items: [
                const DropdownMenuItem(value: null, child: Text('Semua')),
                for (final e in _levels.entries)
                  DropdownMenuItem(value: e.key, child: Text(e.value)),
              ],
              onChanged: (v) => setState(() => _level = v),
            )
          else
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
          // Clear line between the search/filter controls and the results.
          const SizedBox(height: 20),
          const Divider(height: 1),
          const SizedBox(height: 16),
          ...rows.when(
            loading: () => [const Center(child: CircularProgressIndicator())],
            error: (e, _) => [
              ErrorState(
                'Riwayat tidak bisa dibuka.',
                onRetry: () => ref.invalidate(_historyProvider),
              ),
            ],
            data: (items) => items.every((r) => _pending.contains(r.id))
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
                    MenuGroup([
                      for (final r in items)
                        if (!_pending.contains(r.id))
                          Dismissible(
                            key: ValueKey(r.id),
                            onDismissed: (_) => _remove(r),
                            background: _SwipeDelete(Alignment.centerLeft),
                            secondaryBackground: _SwipeDelete(
                              Alignment.centerRight,
                            ),
                            child: Semantics(
                              customSemanticsActions: {
                                const CustomSemanticsAction(
                                  label: 'Hapus dari riwayat',
                                ): () =>
                                    _remove(r),
                              },
                              child: HistoryTile(
                                r,
                                onTap: () => context.push('/result/${r.id}'),
                                onLongPress: () => _remove(r),
                              ),
                            ),
                          ),
                    ]),
                    const SizedBox(height: 12),
                    Text(
                      'Geser ke samping atau tekan lama untuk menghapus.',
                      style: t.bodySmall!.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
          ),
        ],
      ),
    );
  }
}

class _SwipeDelete extends StatelessWidget {
  const _SwipeDelete(this.alignment);

  final Alignment alignment;

  @override
  Widget build(BuildContext context) => Container(
    color: context.risk.danger.container,
    alignment: alignment,
    padding: const EdgeInsets.symmetric(horizontal: 24),
    child: Icon(Icons.delete_rounded, color: context.risk.danger.accent),
  );
}
