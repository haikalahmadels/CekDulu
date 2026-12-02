import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/env.dart';
import '../application/health_provider.dart';

/// M0 placeholder: shows whether the backend is reachable.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final health = ref.watch(healthProvider);
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('CekDulu')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text('Koneksi server', style: text.titleLarge),
          const SizedBox(height: 8),
          Text(Env.apiBaseUrl, style: text.bodySmall),
          const SizedBox(height: 16),
          health.when(
            loading: () => const Text('Memeriksa koneksi…'),
            error: (e, _) => Text(
              'Tidak terhubung ke server.\n$e',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
            data: (d) => Text(
              'Terhubung · status ${d['status']}'
              '${d['fake_externals'] == true ? ' · mode layanan tiruan' : ''}',
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () => ref.invalidate(healthProvider),
            child: const Text('Periksa ulang'),
          ),
        ],
      ),
    );
  }
}
