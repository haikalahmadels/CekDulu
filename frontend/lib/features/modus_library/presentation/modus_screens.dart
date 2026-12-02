import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/rules/rules_providers.dart';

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
    if (m == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Modus tidak ditemukan.')),
      );
    }
    Widget part(String title, String? body) => body == null || body.isEmpty
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(top: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: t.titleMedium),
                const SizedBox(height: 6),
                for (final line in body.split('\n'))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text('• $line', style: t.bodyMedium),
                  ),
              ],
            ),
          );
    return Scaffold(
      appBar: AppBar(title: const Text('Modus penipuan')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(m.title, style: t.titleLarge),
          const SizedBox(height: 8),
          Text(m.summary, style: t.bodyLarge),
          part('Ciri-ciri', m.characteristics),
          if (m.exampleMessage != null) ...[
            const SizedBox(height: 20),
            Text('Contoh pesan (fiktif)', style: t.titleMedium),
            const SizedBox(height: 6),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  '"${m.exampleMessage}"',
                  style: t.bodyMedium!.copyWith(fontStyle: FontStyle.italic),
                ),
              ),
            ),
          ],
          part('Cara menghindari', m.prevention),
          part('Jika telanjur menjadi korban', m.ifVictim),
        ],
      ),
    );
  }
}
