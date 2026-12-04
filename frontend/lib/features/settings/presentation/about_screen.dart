import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/env.dart';
import '../../../core/rules/rules_providers.dart';
import '../application/health_provider.dart';
import '../../../core/ui/kit.dart';
import '../../../core/ui/risk_widgets.dart';
import '../../../domain/entities/verdict.dart';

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
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Center(
            child: Column(
              children: [
                const RiskIcon3D(RiskLevel.safe, size: 88),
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
                data: (d) => Text(
                  'Terhubung · status ${d['status']}'
                  '${d['fake_externals'] == true ? ' · mode layanan tiruan' : ''}',
                ),
              ),
            ),
            ListTile(
              leading: const IconTile(Icons.link_rounded),
              title: const Text('Alamat server'),
              subtitle: Text(Env.apiBaseUrl),
            ),
            ListTile(
              leading: const IconTile(Icons.shield_rounded),
              title: const Text('Versi aturan'),
              subtitle: Text(rules?.version ?? '-'),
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
