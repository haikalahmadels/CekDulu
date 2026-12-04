import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/ui/kit.dart';
import '../../../domain/entities/verdict.dart';
import '../../settings/application/settings_controller.dart';

/// S-02 Onboarding: three short pages, shown once on first start.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pages = PageController();
  int _page = 0;

  static const _content = [
    (
      'Ragu dengan pesan, file, atau nomor?',
      'CekDulu memberi tahu apakah aman, perlu waspada, atau berbahaya, dengan bahasa yang mudah.',
    ),
    (
      'Bagikan langsung dari WhatsApp',
      'Tekan lama pesan atau file, ketuk Bagikan, lalu pilih CekDulu. Hasilnya keluar dalam hitungan detik.',
    ),
    (
      'Ajak keluarga menemani',
      'Dengan Mode Pendamping, keluarga Anda diberi tahu saat Anda menemukan sesuatu yang berbahaya.',
    ),
  ];

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _next() => _page == _content.length - 1
      ? context.go('/onboarding/privacy')
      : _pages.nextPage(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
        );

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => context.go('/onboarding/privacy'),
                child: const Text('Lewati'),
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pages,
                onPageChanged: (i) => setState(() => _page = i),
                children: [
                  for (final (i, (title, body)) in _content.indexed)
                    ListView(
                      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                      children: [
                        Center(child: _art(i, context)),
                        const SizedBox(height: 32),
                        Text(
                          title,
                          style: t.headlineSmall!.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          body,
                          style: t.bodyLarge!.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
            // Space below so the dots do not touch the button bar's line.
            Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: Semantics(
                label: 'Halaman ${_page + 1} dari ${_content.length}',
                child: ExcludeSemantics(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < _content.length; i++)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: i == _page ? 24 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: i == _page ? scheme.primary : scheme.outline,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomActions([
        FilledButton(
          onPressed: _next,
          child: Text(_page == _content.length - 1 ? 'Mulai' : 'Lanjut'),
        ),
      ]),
    );
  }

  /// One simple picture per page, drawn from the app's own icons.
  Widget _art(int page, BuildContext context) {
    final risk = context.risk;
    return switch (page) {
      0 => Column(
        children: [
          for (final (level, label) in const [
            (RiskLevel.safe, 'Aman'),
            (RiskLevel.caution, 'Waspada'),
            (RiskLevel.danger, 'Bahaya'),
          ])
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              // Grows with large text instead of overflowing a fixed width.
              child: Container(
                constraints: const BoxConstraints(maxWidth: 280),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: risk.of(level).container,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    Icon(risk.of(level).icon, color: risk.of(level).accent),
                    const SizedBox(width: 12),
                    Flexible(
                      child: Text(
                        label,
                        style: Theme.of(context).textTheme.titleMedium!
                            .copyWith(color: risk.of(level).onContainer),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
      1 => const _BigIcon(
        Icons.share_rounded,
        Color(0xFFE6F7EE),
        Color(0xFF0F7A4C),
      ),
      _ => const _BigIcon(
        Icons.family_restroom_rounded,
        Color(0xFFE6F1FF),
        Color(0xFF1F65B5),
      ),
    };
  }
}

class _BigIcon extends StatelessWidget {
  const _BigIcon(this.icon, this.tint, this.color);

  final IconData icon;
  final Color tint;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = tintPair(context, tint, color);
    return ExcludeSemantics(
      child: Container(
        width: 168,
        height: 168,
        decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
        child: Icon(icon, size: 80, color: fg),
      ),
    );
  }
}

/// S-03 Privacy and anonymous statistics (PRD F-17 AC6): explained once,
/// before the first check; the choice can be changed later in Pengaturan.
class PrivacyConsentScreen extends ConsumerStatefulWidget {
  const PrivacyConsentScreen({super.key});

  @override
  ConsumerState<PrivacyConsentScreen> createState() =>
      _PrivacyConsentScreenState();
}

class _PrivacyConsentScreenState extends ConsumerState<PrivacyConsentScreen> {
  bool _stats = true; // PRD F-17 AC6: on by default

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Privasi Anda')),
      body: ListView(
        padding: kPagePadding,
        children: [
          Text('Sebelum mulai, ini yang perlu Anda tahu:', style: t.bodyLarge),
          const SizedBox(height: 16),
          const MenuGroup([
            ListTile(
              leading: IconTile(Icons.phone_android_rounded),
              title: Text('File & screenshot diperiksa di HP Anda'),
              subtitle: Text('Tidak dikirim ke mana pun.'),
            ),
            ListTile(
              leading: IconTile(Icons.lock_rounded),
              title: Text('Nomor & link dikirim tersamar'),
              subtitle: Text('Hanya untuk dicocokkan dengan laporan.'),
            ),
            ListTile(
              leading: IconTile(Icons.person_off_rounded),
              title: Text('Tanpa akun pun bisa'),
              subtitle: Text('Akun hanya untuk melapor dan Mode Pendamping.'),
            ),
          ]),
          const SizedBox(height: 16),
          MenuGroup([
            SwitchListTile(
              value: _stats,
              onChanged: (v) => setState(() => _stats = v),
              title: const Text('Kirim statistik anonim'),
              subtitle: const Text(
                'Hanya jenis pemeriksaan dan tingkat risikonya, tanpa isi pesan, nomor, atau link. Bisa diubah kapan saja di Pengaturan.',
              ),
            ),
          ], indent: 16),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => context.push('/settings/privacy'),
              child: const Text('Baca cara kerja & kebijakan privasi'),
            ),
          ),
        ],
      ),
      bottomNavigationBar: BottomActions([
        FilledButton(
          onPressed: () async {
            // Saving the choice also marks the explanation as seen, so this
            // flow is not shown again.
            await ref.read(settingsProvider.notifier).setShareStats(_stats);
            if (context.mounted) context.go('/');
          },
          child: const Text('Setuju dan mulai'),
        ),
      ]),
    );
  }
}
