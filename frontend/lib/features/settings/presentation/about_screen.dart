import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/env.dart';
import '../../../core/rules/rules_providers.dart';
import '../application/health_provider.dart';

/// S-63 Tentang & koneksi server.
class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final health = ref.watch(healthProvider);
    final rules = ref.watch(rulesPackProvider).value;
    final t = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Tentang & koneksi server')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text('Koneksi server', style: t.titleMedium),
          const SizedBox(height: 4),
          Text(Env.apiBaseUrl, style: t.bodySmall),
          const SizedBox(height: 12),
          health.when(
            loading: () => const Text('Memeriksa koneksi…'),
            error: (e, _) => const Text(
              'Server CekDulu sedang tidak bisa dihubungi. '
              'Pemeriksaan file tetap bisa dilakukan di HP Anda.',
            ),
            data: (d) => Text(
              'Terhubung · status ${d['status']}'
              '${d['fake_externals'] == true ? ' · mode layanan tiruan' : ''}',
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () => ref.invalidate(healthProvider),
            child: const Text('Periksa ulang'),
          ),
          const SizedBox(height: 24),
          Text('Versi aturan', style: t.titleMedium),
          const SizedBox(height: 4),
          Text(rules?.version ?? '-', style: t.bodyMedium),
        ],
      ),
    );
  }
}
