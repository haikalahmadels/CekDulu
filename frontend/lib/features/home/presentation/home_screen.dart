import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/rules/rules_providers.dart';
import '../../../core/storage/app_database.dart';
import '../../../core/ui/format.dart';
import '../../../core/ui/risk_widgets.dart';
import '../../../domain/entities/scan_input.dart';
import '../../../domain/entities/verdict.dart';
import '../../history/data/history_repository.dart';

/// The three newest checks for "Terakhir dicek". Errors hide the section.
final _recentProvider = FutureProvider.autoDispose<List<HistoryRow>>(
  (ref) async =>
      (await ref.watch(historyRepositoryProvider).list()).take(3).toList(),
);

/// S-10 Beranda Periksa, Super-app layout (DESIGN §5): search-first green
/// header, service menu, modus cards, recent checks.
class HomeScreen extends ConsumerWidget {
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
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final modus = ref.watch(rulesPackProvider).value?.modus.values.take(4);
    final recent = ref.watch(_recentProvider).value ?? const [];
    final services = [
      _Service(
        Icons.chat_bubble_rounded,
        const Color(0xFFB0185A),
        const Color(0xFFFFEAF1),
        'Pesan & link',
        'Tempel pesan atau link',
        () => context.push('/input/text'),
      ),
      _Service(
        Icons.dialpad_rounded,
        const Color(0xFF0F7A4C),
        const Color(0xFFE6F7EE),
        'Nomor & rekening',
        'Cek nomor HP atau rekening',
        () => context.push('/input/identifier'),
      ),
      _Service(
        Icons.android_rounded,
        const Color(0xFF8A5A00),
        const Color(0xFFFFF4DC),
        'File APK',
        'Cek file aplikasi APK',
        () => _pickApk(context),
      ),
      _Service(
        Icons.image_search_rounded,
        const Color(0xFF1F65B5),
        const Color(0xFFE6F1FF),
        'Screenshot',
        'Cek screenshot',
        () => _pickImages(context),
      ),
    ];
    // Four columns break labels from the app's largest size (1.3x, seen on
    // device: "Screensh/ot"); two fit.
    final columns = MediaQuery.textScalerOf(context).scale(1) > 1.2 ? 2 : 4;

    // Green strip behind the status bar: scrolled content slid under the
    // clock (seen on device). White icons stay readable on it.
    final statusBar = ColoredBox(
      color: AppTheme.headerGradient.first,
      child: SizedBox(
        height: MediaQuery.viewPaddingOf(context).top,
        width: double.infinity,
      ),
    );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: Stack(
          children: [
            ListView(
              padding: EdgeInsets.zero,
              children: [
                const _Header(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 2),
                      GridView.count(
                        crossAxisCount: columns,
                        // No default padding: it adds the status-bar inset again
                        // (an empty band under the header on device).
                        padding: EdgeInsets.zero,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 8,
                        childAspectRatio: columns == 4 ? .62 : .8,
                        children: [for (final s in services) _ServiceTile(s)],
                      ),
                      if (modus != null && modus.isNotEmpty) ...[
                        const SizedBox(height: 24),
                        Text(
                          'Kenali modusnya',
                          style: t.titleLarge!.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 12),
                        // Swipe cards; Row sizes to its tallest card, so large text
                        // grows the strip instead of clipping it.
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          clipBehavior: Clip.none,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (final (i, m) in modus.indexed)
                                Padding(
                                  padding: const EdgeInsets.only(right: 12),
                                  child: _ModusCard(
                                    title: m.title,
                                    summary: m.summary,
                                    colors:
                                        _modusColors[i % _modusColors.length],
                                    onTap: () =>
                                        context.push('/modus/${m.code}'),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                      if (recent.isNotEmpty) ...[
                        const SizedBox(height: 24),
                        Text(
                          'Terakhir dicek',
                          style: t.titleLarge!.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Card(
                          clipBehavior: Clip.antiAlias,
                          child: Column(
                            children: [
                              for (final r in recent)
                                ListTile(
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 4,
                                  ),
                                  leading: RiskIcon(
                                    RiskLevel.values.byName(r.level),
                                  ),
                                  title: Text(
                                    r.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  subtitle: Text(
                                    '${_levelName[RiskLevel.values.byName(r.level)]} · '
                                    '${formatDateTime(DateTime.fromMillisecondsSinceEpoch(r.createdAt, isUtc: true))}',
                                  ),
                                  trailing: const Icon(
                                    Icons.chevron_right_rounded,
                                  ),
                                  onTap: () => context.push('/result/${r.id}'),
                                ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 24),
                      Card(
                        color: scheme.surfaceContainerLow,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(Icons.chat_rounded, color: scheme.primary),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Dari WhatsApp: tekan lama file atau pesan → Bagikan → CekDulu. '
                                  'Atau ketuk file APK → Buka dengan → CekDulu.',
                                  style: t.bodyMedium,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            statusBar,
          ],
        ),
      ),
    );
  }
}

const _levelName = {
  RiskLevel.danger: 'Bahaya',
  RiskLevel.caution: 'Waspada',
  RiskLevel.safe: 'Aman',
};

/// White text keeps 4.5:1 on both stops of each gradient.
const _modusColors = [
  [Color(0xFF6D28D9), Color(0xFF4338CA)],
  [Color(0xFFC2410C), Color(0xFF9F1239)],
  [Color(0xFF0F766E), Color(0xFF115E59)],
  [Color(0xFF1D4ED8), Color(0xFF1E3A8A)],
];

/// Green header: wordmark plus the paste field that opens S-11.
class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: AppTheme.headerGradient,
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  'CekDulu',
                  style: t.headlineSmall!.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Ragu dengan pesan, file, atau nomor? Cek dulu di sini.',
                style: t.titleMedium!.copyWith(color: Colors.white),
              ),
              const SizedBox(height: 16),
              Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                elevation: 6,
                shadowColor: const Color(0x33003C23),
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => context.push('/input/text'),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 56),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.search_rounded, color: muted),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Tempel pesan, link, atau nomor…',
                              style: t.bodyLarge!.copyWith(color: muted),
                            ),
                          ),
                          const Icon(
                            Icons.content_paste_rounded,
                            color: AppTheme.primary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Service {
  const _Service(
    this.icon,
    this.color,
    this.tint,
    this.label,
    this.semantic,
    this.onTap,
  );

  final IconData icon;

  /// Icon colour; >= 3:1 on [tint].
  final Color color;
  final Color tint;
  final String label;
  final String semantic;
  final VoidCallback onTap;
}

/// One service-menu entry: icon on a tinted square, short label under it.
class _ServiceTile extends StatelessWidget {
  const _ServiceTile(this.s);

  final _Service s;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: s.semantic,
      excludeSemantics: true,
      child: InkWell(
        onTap: s.onTap,
        borderRadius: BorderRadius.circular(20),
        child: Column(
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: s.tint,
                borderRadius: BorderRadius.circular(24),
              ),
              alignment: Alignment.center,
              child: Icon(s.icon, size: 34, color: s.color),
            ),
            const SizedBox(height: 8),
            Text(
              s.label,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall!.copyWith(
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Kenali modusnya" card; opens S-22.
class _ModusCard extends StatelessWidget {
  const _ModusCard({
    required this.title,
    required this.summary,
    required this.colors,
    required this.onTap,
  });

  final String title;
  final String summary;
  final List<Color> colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Material(
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        width: 260,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: colors,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: t.titleMedium!.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  summary,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: t.bodySmall!.copyWith(color: Colors.white),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
