import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/rules/rules_providers.dart';
import '../../../core/ui/kit.dart';

/// S-21 Pustaka modus (PRD F-15). Content comes with the rules pack, so it works offline.
class ModusLibraryScreen extends ConsumerWidget {
  const ModusLibraryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pack = ref.watch(rulesPackProvider).value;
    return Scaffold(
      appBar: AppBar(title: const Text('Pustaka modus penipuan')),
      body: pack == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (final m in pack.modus.values)
                  Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: const IconTile(Icons.menu_book_rounded),
                      title: Text(m.title),
                      subtitle: Text(m.summary),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => context.push('/modus/${m.code}'),
                    ),
                  ),
              ],
            ),
    );
  }
}

/// S-22 Detail modus.
class ModusDetailScreen extends ConsumerWidget {
  const ModusDetailScreen({super.key, required this.code});

  final String code;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final m = ref.watch(rulesPackProvider).value?.modus[code];
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    if (m == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Modus tidak ditemukan.')),
      );
    }
    Widget part(String title, String? body) => body == null || body.isEmpty
        ? const SizedBox.shrink()
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionTitle(title),
              NumberedSteps([
                for (final line in body.split('\n'))
                  if (line.trim().isNotEmpty) line.trim(),
              ]),
            ],
          );
    return Scaffold(
      appBar: AppBar(title: const Text('Modus penipuan')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  m.title,
                  style: t.titleLarge!.copyWith(
                    fontWeight: FontWeight.w800,
                    color: scheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  m.summary,
                  style: t.bodyLarge!.copyWith(
                    color: scheme.onPrimaryContainer,
                  ),
                ),
              ],
            ),
          ),
          part('Ciri-ciri', m.characteristics),
          if (m.exampleMessage != null) ...[
            const SectionTitle('Contoh pesan (fiktif)'),
            // Chat-bubble shape: it reads as a message, not as advice.
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLow,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(4),
                  topRight: Radius.circular(18),
                  bottomLeft: Radius.circular(18),
                  bottomRight: Radius.circular(18),
                ),
              ),
              child: Text(m.exampleMessage!, style: t.bodyMedium),
            ),
          ],
          part('Cara menghindari', m.prevention),
          part('Jika telanjur menjadi korban', m.ifVictim),
        ],
      ),
    );
  }
}
