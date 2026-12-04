import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/network/api_client.dart';
import '../../../core/platform/ocr.dart';
import '../../../core/platform/platform_channels.dart';
import '../../../core/rules/rules_providers.dart';
import '../../../core/ui/risk_widgets.dart';
import '../../../domain/entities/scan_input.dart';
import '../../../domain/entities/verdict.dart';
import '../../../domain/extraction/entity_extractor.dart';
import '../../../domain/scan/scan_orchestrator.dart';
import '../../../core/telemetry/telemetry.dart';
import '../../guardian/application/guardian_notifier.dart';
import '../../history/data/history_repository.dart';
import '../../settings/application/settings_controller.dart';

/// S-13: progress of one check, then hands over to the result screen.
class ScanScreen extends ConsumerStatefulWidget {
  const ScanScreen({super.key, required this.input});

  final ScanInput input;

  @override
  ConsumerState<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends ConsumerState<ScanScreen> {
  static const _apkLabels = {
    ScanStep.prepare: 'Membaca file di HP Anda',
    ScanStep.analyzeLocal: 'Memeriksa izin aplikasi',
    ScanStep.checkServer: 'Mencocokkan dengan database antivirus',
    ScanStep.compose: 'Menyusun hasil',
  };
  static const _imageLabels = {
    ScanStep.prepare: 'Membaca tulisan di gambar',
    ScanStep.analyzeLocal: 'Mencari link, nomor, dan nama pinjol',
    ScanStep.checkServer: 'Memeriksa ke server',
    ScanStep.compose: 'Menyusun hasil',
  };
  static const _messageLabels = {
    ScanStep.prepare: 'Membaca pesan',
    ScanStep.analyzeLocal: 'Mencari pola penipuan',
    ScanStep.checkServer: 'Memeriksa link ke server',
    ScanStep.compose: 'Menyusun hasil',
  };

  final _status = {for (final s in ScanStep.values) s: StepStatus.waiting};
  String? _error;

  @override
  void initState() {
    super.initState();
    switch (widget.input) {
      case final ApkInput apk:
        _run(
          (o, onStep) => o.runApk(apk.path, apk.name, onStep),
          // PRD F-01 AC5: the received file is removed once the check is over.
          cleanup: () => _deleteQuietly(apk.path),
        );
      case MessageInput(:final text):
        _run((o, onStep) => o.runMessage(text, onStep));
      case ImagesInput(:final paths):
        _readImages(paths);
      case ReviewedInput(:final text, :final entities):
        _run((o, onStep) => o.runMessage(text, onStep, entities: entities));
      case UnsupportedInput() || UnreadableInput():
        break;
    }
  }

  /// Shows the error and stops any spinner that was still turning.
  void _fail(String message) => setState(() {
    _error = message;
    _status.updateAll(
      (_, s) => s == StepStatus.running ? StepStatus.waiting : s,
    );
  });

  static void _deleteQuietly(String path) {
    try {
      File(path).deleteSync();
    } on FileSystemException {
      // already gone
    }
  }

  /// PRD F-06: OCR on the phone, images deleted right after, then the user
  /// reviews what was found before anything is sent.
  Future<void> _readImages(List<String> paths) async {
    setState(() => _status[ScanStep.prepare] = StepStatus.running);
    try {
      final text = await Ocr.readText(paths.take(5).toList());
      final pack = await ref.read(rulesPackProvider.future);
      if (!mounted) return;
      if (text.trim().isEmpty) {
        _fail(
          'Kami tidak menemukan tulisan yang jelas di gambar ini. '
          'Coba gambar yang lebih tajam, atau ketik manual.',
        );
        return;
      }
      context.pushReplacement(
        '/scan/review',
        extra: (text, EntityExtractor(pack).extract(text)),
      );
    } catch (e, st) {
      debugPrint('ocr failed: $e $st');
      if (mounted) {
        _fail('Gambar tidak bisa dibaca. Coba lagi.');
      }
    } finally {
      for (final p in paths) {
        _deleteQuietly(p);
      }
    }
  }

  Future<void> _run(
    Future<ScanVerdict> Function(ScanOrchestrator o, OnStep onStep) check, {
    void Function()? cleanup,
  }) async {
    try {
      final pack = await ref.read(rulesPackProvider.future);
      final orchestrator = ScanOrchestrator(
        pack: pack,
        inspectApk: ApkInspectorChannel.inspect,
        // PRD F-17 AC5: offline-only never contacts the server.
        fetchSignals: (await ref.read(settingsProvider.future)).offlineOnly
            ? ({
                urls = const [],
                apkHashes = const [],
                identifiers = const [],
              }) async => null
            : ref.read(signalsApiProvider).fetch,
      );
      final verdict = await check(orchestrator, (step, status) {
        if (mounted) setState(() => _status[step] = status);
      });
      ref.read(verdictStoreProvider)[verdict.id] = verdict;
      // PRD F-11: keep it on this phone; a storage problem must not hide the result.
      final inputType = switch (widget.input) {
        ApkInput() => 'apk',
        ReviewedInput(:final text) when text.trim().isEmpty => 'manual',
        ReviewedInput() => 'image',
        _ => 'text',
      };
      // PRD F-14: in the background; the result never waits for it.
      ref
          .read(guardianNotifierProvider)
          .afterScan(verdict, inputType: inputType);
      ref.read(telemetryProvider).record(verdict, inputType: inputType);
      try {
        await ref
            .read(historyRepositoryProvider)
            .save(verdict, inputType: inputType);
      } catch (e) {
        debugPrint('history save failed: $e');
      }
      if (mounted) context.pushReplacement('/result/${verdict.id}');
    } catch (e, st) {
      debugPrint('scan failed: $e $st');
      if (mounted) _fail('Pemeriksaan gagal. Coba lagi.');
    } finally {
      cleanup?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final message = switch (widget.input) {
      ApkInput() || MessageInput() || ImagesInput() || ReviewedInput() => null,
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
                _StepRow(
                  (switch (widget.input) {
                    ApkInput() => _apkLabels,
                    ImagesInput() || ReviewedInput() => _imageLabels,
                    _ => _messageLabels,
                  })[step]!,
                  _status[step]!,
                ),
              const SizedBox(height: 24),
              if (_error != null) ...[
                Text(
                  _error!,
                  style: t.bodyMedium!.copyWith(
                    color: context.risk.danger.accent,
                  ),
                ),
                const SizedBox(height: 24),
              ],
              PrivacyNote(switch (widget.input) {
                ApkInput() => 'File diperiksa di HP Anda. Yang dikirim ke server hanya sidik jarinya (hash), bukan filenya.',
                ImagesInput() || ReviewedInput() => 'Gambar dibaca di HP Anda dan tidak dikirim. Yang dikirim ke server hanya link dan nomor.',
                _ => 'Isi pesan diperiksa di HP Anda. Yang dikirim ke server hanya link dan nomornya.',
              }),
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
        Icon(Icons.check_circle_rounded, color: context.risk.safe.accent),
        label,
        'selesai',
      ),
      StepStatus.skipped => (
        Icon(Icons.warning_rounded, color: context.risk.caution.accent),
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
