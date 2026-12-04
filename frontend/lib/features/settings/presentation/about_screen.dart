import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/env.dart';
import '../../../core/rules/rules_providers.dart';
import '../application/health_provider.dart';
import '../../../core/ui/kit.dart';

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
        padding: kPagePadding,
        children: [
          Center(
            child: Column(
              children: [
                const BrandMark(size: 88),
                const SizedBox(height: 8),
                Text(
                  'CekDulu',
                  style: t.headlineSmall!.copyWith(fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          MenuGroup([
            ListTile(
              leading: const IconTile(Icons.dns_rounded),
              title: const Text('Koneksi server'),
              subtitle: health.when(
                loading: () => const Text('Memeriksa koneksi…'),
                error: (e, _) => const Text(
                  'Server CekDulu sedang tidak bisa dihubungi. '
                  'Pemeriksaan file tetap bisa dilakukan di HP Anda.',
                ),
                data: (_) => const Text('Terhubung'),
              ),
            ),
            ListTile(
              leading: const IconTile(Icons.shield_rounded),
              title: const Text('Versi aturan pemeriksaan'),
              subtitle: Text(rules?.version ?? 'Belum diunduh'),
            ),
            // Addresses and status codes help support, not Bu Sri: folded away.
            ExpansionTile(
              leading: const IconTile(Icons.code_rounded),
              title: const Text('Info teknis'),
              childrenPadding: const EdgeInsets.fromLTRB(72, 0, 16, 16),
              expandedCrossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SelectableText(
                  'Alamat server: ${Env.apiBaseUrl}',
                  style: t.bodySmall,
                ),
                if (health.value case final d?)
                  Text(
                    'Status: ${d['status']}'
                    '${d['fake_externals'] == true ? ' · layanan tiruan' : ''}',
                    style: t.bodySmall,
                  ),
              ],
            ),
          ]),
          const SizedBox(height: 16),
          OutlinedButton(
            onPressed: () => ref.invalidate(healthProvider),
            child: const Text('Periksa ulang koneksi'),
          ),
        ],
      ),
    );
  }
}
