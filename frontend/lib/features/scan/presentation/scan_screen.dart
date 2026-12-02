import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/platform/platform_channels.dart';
import '../../../core/rules/rules_providers.dart';
import '../../../core/ui/risk_widgets.dart';
import '../../../domain/entities/scan_input.dart';
import '../../../domain/scan/scan_orchestrator.dart';

/// S-13: progress of one check, then hands over to the result screen.
class ScanScreen extends ConsumerStatefulWidget {
  const ScanScreen({super.key, required this.input});

  final ScanInput input;

  @override
  ConsumerState<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends ConsumerState<ScanScreen> {
  static const _labels = {
    ScanStep.readFile: 'Membaca file di HP Anda',
    ScanStep.checkPermissions: 'Memeriksa izin aplikasi',
    ScanStep.reputation: 'Mencocokkan dengan database antivirus',
    ScanStep.compose: 'Menyusun hasil',
  };

  final _status = {for (final s in ScanStep.values) s: StepStatus.waiting};
  String? _error;

  @override
  void initState() {
    super.initState();
    switch (widget.input) {
      case final ApkInput apk:
        _runApk(apk);
      case ImagesInput(:final paths):
        // shortcut: OCR lands in M3; until then shared images are dropped at once.
        for (final p in paths) {
          _deleteQuietly(p);
        }
      case MessageInput() || UnsupportedInput() || UnreadableInput():
        break;
    }
  }

  static void _deleteQuietly(String path) {
    try {
      File(path).deleteSync();
    } on FileSystemException {
      // already gone
    }
  }

  Future<void> _runApk(ApkInput apk) async {
    try {
      final pack = await ref.read(rulesPackProvider.future);
      final verdict =
          await ScanOrchestrator(
            pack: pack,
            inspectApk: ApkInspectorChannel.inspect,
          ).runApk(apk.path, apk.name, (step, status) {
            if (mounted) setState(() => _status[step] = status);
          });
      ref.read(verdictStoreProvider)[verdict.id] = verdict;
      if (mounted) context.pushReplacement('/result/${verdict.id}');
    } catch (e, st) {
      debugPrint('scan failed: $e $st');
      if (mounted) setState(() => _error = 'Pemeriksaan gagal. Coba lagi.');
    } finally {
      // PRD F-01 AC5: the received file is removed once the check is over.
      _deleteQuietly(apk.path);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final message = switch (widget.input) {
      ApkInput() => null,
      MessageInput() || ImagesInput() =>
        'Pemeriksaan pesan dan screenshot belum tersedia di versi ini. '
            'Untuk sekarang, yang bisa diperiksa adalah file aplikasi (APK).',
      UnreadableInput() =>
        'File tidak bisa dibuka. Coba bagikan ulang dari aplikasi asalnya.',
      UnsupportedInput() =>
        'CekDulu belum bisa memeriksa jenis file ini. Yang bisa diperiksa: '
            'pesan, link, nomor, file APK, dan screenshot.',
    };

    return Scaffold(
      appBar: AppBar(
        title: Text(message == null ? 'Memeriksa…' : 'Pemeriksaan'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (message != null) ...[
              Text(message, style: t.bodyLarge),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: () => context.go('/'),
                child: const Text('Kembali ke beranda'),
              ),
            ] else ...[
              for (final step in ScanStep.values)
                _StepRow(_labels[step]!, _status[step]!),
              const SizedBox(height: 24),
              if (_error != null) ...[
                Text(
                  _error!,
                  style: t.bodyMedium!.copyWith(
                    color: RiskPalette.danger.accent,
                  ),
                ),
                const SizedBox(height: 24),
              ],
              const PrivacyNote(
                'File diperiksa di HP Anda dan tidak dikirim ke mana pun.',
              ),
              const SizedBox(height: 24),
              OutlinedButton(
                onPressed: () => context.go('/'),
                child: Text(_error == null ? 'Batalkan' : 'Kembali'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow(this.label, this.status);

  final String label;
  final StepStatus status;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final (Widget icon, String text, String state) = switch (status) {
      StepStatus.waiting => (
        Icon(Icons.radio_button_unchecked_rounded, color: muted),
        label,
        'menunggu',
      ),
      StepStatus.running => (
        const SizedBox.square(
          dimension: 24,
          child: CircularProgressIndicator(strokeWidth: 3),
        ),
        '$label…',
        'berjalan',
      ),
      StepStatus.done => (
        Icon(Icons.check_circle_rounded, color: RiskPalette.safe.accent),
        label,
        'selesai',
      ),
      StepStatus.skipped => (
        Icon(Icons.warning_rounded, color: RiskPalette.caution.accent),
        'Belum bisa memeriksa ke server. Hasil memakai pemeriksaan di HP.',
        'dilewati',
      ),
    };
    return Semantics(
      label: '$text, $state',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            icon,
            const SizedBox(width: 12),
            Expanded(
              child: Text(text, style: Theme.of(context).textTheme.bodyLarge),
            ),
          ],
        ),
      ),
    );
  }
}
