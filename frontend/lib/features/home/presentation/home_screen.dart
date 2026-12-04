import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/entities/scan_input.dart';
import '../../settings/application/settings_controller.dart';

/// S-10 Beranda Periksa. Other entry points arrive with their milestones.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  Future<void> _pickApk(BuildContext context) async {
    final file = await FilePicker.pickFile();
    if (file?.path == null || !context.mounted) return;
    final input = file!.name.toLowerCase().endsWith('.apk')
        ? ApkInput(file.path!, file.name)
        : const UnsupportedInput();
    context.push('/scan', extra: input);
  }

  Future<void> _pickImages(BuildContext context) async {
    final files = await FilePicker.pickFiles(type: FileType.image);
    final paths = [for (final f in files) ?f.path];
    if (paths.isEmpty || !context.mounted) return;
    // PRD F-06 AC4: up to 5 images per check.
    context.push('/scan', extra: ImagesInput(paths.take(5).toList()));
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('CekDulu')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Ragu dengan pesan, file, atau nomor? Cek dulu di sini.',
              style: t.titleLarge,
            ),
            const _StatsNotice(),
            const SizedBox(height: 24),
            _ActionTile(
              icon: Icons.content_paste_rounded,
              label: 'Tempel pesan atau link',
              onTap: () => context.push('/input/text'),
            ),
            const SizedBox(height: 12),
            _ActionTile(
              icon: Icons.pin_rounded,
              label: 'Cek nomor HP / rekening',
              onTap: () => context.push('/input/identifier'),
            ),
            const SizedBox(height: 12),
            _ActionTile(
              icon: Icons.inventory_2_rounded,
              label: 'Cek file aplikasi (APK)',
              onTap: () => _pickApk(context),
            ),
            const SizedBox(height: 12),
            _ActionTile(
              icon: Icons.image_search_rounded,
              label: 'Cek screenshot',
              onTap: () => _pickImages(context),
            ),
            const SizedBox(height: 24),
            Card(
              color: scheme.surfaceContainerLow,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Tip', style: t.titleMedium),
                    const SizedBox(height: 4),
                    Text(
                      'Dari WhatsApp: tekan lama file atau pesan → Bagikan → CekDulu. '
                      'Atau ketuk file APK → Buka dengan → CekDulu.',
                      style: t.bodyMedium,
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

/// Large action card (DESIGN §7 `ActionTile`): min 72 dp, whole card tappable.
class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      color: scheme.primaryContainer,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 72),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Icon(icon, size: 32, color: scheme.onPrimaryContainer),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    label,
                    style: Theme.of(context).textTheme.titleMedium!
                        .copyWith(color: scheme.onPrimaryContainer),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// PRD F-17 AC6: anonymous statistics are on by default and explained once.
class _StatsNotice extends ConsumerWidget {
  const _StatsNotice();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider).value;
    if (s == null || s.statsNoticeSeen) return const SizedBox.shrink();
    final c = ref.read(settingsProvider.notifier);
    return Card(
      margin: const EdgeInsets.only(top: 16),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'CekDulu mengirim statistik anonim: jenis pemeriksaan dan tingkat risikonya saja, tanpa isi pesan, nomor, atau link. Bisa dimatikan kapan saja di Pengaturan.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            // Wrap, not Row: at 2x text the two buttons do not fit one line.
            Wrap(
              alignment: WrapAlignment.end,
              children: [
                TextButton(
                  onPressed: () => c.setShareStats(false),
                  child: const Text('Matikan'),
                ),
                TextButton(
                  onPressed: () => c.setShareStats(true),
                  child: const Text('Mengerti'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
