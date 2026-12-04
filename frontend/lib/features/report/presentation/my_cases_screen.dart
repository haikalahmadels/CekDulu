import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_error.dart';
import '../../../core/ui/format.dart';
import '../data/report_api.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/ui/kit.dart';

final _myReports = FutureProvider.autoDispose(
  (ref) => ref.watch(reportApiProvider).mine('/reports/mine'),
);
final _myDisputes = FutureProvider.autoDispose(
  (ref) => ref.watch(reportApiProvider).mine('/disputes/mine'),
);

/// S-41/S-44: my reports and disputes with their status (PRD F-13 AC5).
class MyCasesScreen extends ConsumerWidget {
  const MyCasesScreen({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DefaultTabController(
      length: 2,
      initialIndex: initialTab,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Laporan & sanggahan saya'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Laporan'),
              Tab(text: 'Sanggahan'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _CaseList(
              provider: _myReports,
              empty: 'Anda belum pernah melapor.',
              canWithdraw: true,
            ),
            _CaseList(
              provider: _myDisputes,
              empty: 'Anda belum pernah mengajukan sanggahan.',
            ),
          ],
        ),
      ),
    );
  }
}

class _CaseList extends ConsumerWidget {
  const _CaseList({
    required this.provider,
    required this.empty,
    this.canWithdraw = false,
  });

  final FutureProvider<List<CaseItem>> provider;
  final String empty;
  final bool canWithdraw;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    return ref
        .watch(provider)
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Text(ApiError.from(e).message),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () => ref.invalidate(provider),
                  child: const Text('Coba lagi'),
                ),
              ],
            ),
          ),
          data: (items) => items.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(empty, style: t.bodyLarge),
                )
              : RefreshIndicator(
                  onRefresh: () => ref.refresh(provider.future),
                  child: ListView(
                    padding: kPagePadding,
                    children: [
                      for (final c in items)
                        Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text(
                                      '${c.typeLabel} · ${c.masked}',
                                      style: t.titleMedium,
                                    ),
                                    _StatusBadge(c.status, c.statusLabel),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                if (c.modusTitle != null)
                                  Text(c.modusTitle!, style: t.bodySmall),
                                Text(
                                  formatDateTime(c.createdAt),
                                  style: t.bodySmall,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  c.text,
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: t.bodyMedium,
                                ),
                                if (canWithdraw && c.status == 'pending')
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: TextButton(
                                      onPressed: () async {
                                        final yes = await showDialog<bool>(
                                          context: context,
                                          builder: (context) => AlertDialog(
                                            title: const Text(
                                              'Tarik laporan ini?',
                                            ),
                                            content: const Text(
                                              'Laporan dan buktinya dihapus.',
                                            ),
                                            actions: [
                                              TextButton(
                                                onPressed: () => Navigator.pop(
                                                  context,
                                                  false,
                                                ),
                                                child: const Text('Batal'),
                                              ),
                                              TextButton(
                                                onPressed: () => Navigator.pop(
                                                  context,
                                                  true,
                                                ),
                                                child: const Text(
                                                  'Tarik laporan',
                                                ),
                                              ),
                                            ],
                                          ),
                                        );
                                        if (yes != true) return;
                                        try {
                                          await ref
                                              .read(reportApiProvider)
                                              .withdrawReport(c.uuid);
                                          ref.invalidate(provider);
                                        } on ApiError catch (e) {
                                          if (context.mounted) {
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                                  SnackBar(
                                                    content: Text(e.message),
                                                  ),
                                                );
                                          }
                                        }
                                      },
                                      child: const Text('Tarik laporan'),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
        );
  }
}

/// Case status as icon + text on the matching risk colours (never colour alone).
class _StatusBadge extends StatelessWidget {
  const _StatusBadge(this.status, this.label);

  final String status;
  final String label;

  @override
  Widget build(BuildContext context) {
    final r = context.risk;
    final (p, icon) = switch (status) {
      'pending' => (r.caution, Icons.schedule_rounded),
      'accepted' => (r.safe, Icons.check_rounded),
      'rejected' => (r.danger, Icons.close_rounded),
      _ => (r.unknown, Icons.inventory_2_outlined), // archived
    };
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 3, 12, 3),
      decoration: BoxDecoration(
        color: p.container,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: p.accent),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelLarge!
                  .copyWith(color: p.onContainer, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
