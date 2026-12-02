import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../../core/rules/rules_providers.dart';
import '../../../core/ui/risk_widgets.dart';
import '../../history/data/history_repository.dart';
import '../data/evidence_pdf.dart';

/// S-19: optional details, then a preview to save, share or print (PRD F-10).
class EvidenceScreen extends ConsumerStatefulWidget {
  const EvidenceScreen({super.key, required this.scanId});

  final String scanId;

  @override
  ConsumerState<EvidenceScreen> createState() => _EvidenceScreenState();
}

class _EvidenceScreenState extends ConsumerState<EvidenceScreen> {
  final _chronology = TextEditingController();
  final _name = TextEditingController();
  final _contact = TextEditingController();
  final List<(String, Uint8List)> _attachments = [];
  bool _preview = false;

  @override
  void dispose() {
    for (final c in [_chronology, _name, _contact]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<Uint8List> _build() async {
    final scan = (await ref.read(verdictProvider(widget.scanId).future))!;
    final pack = await ref.read(rulesPackProvider.future);
    Future<pw.Font> font(String f) async =>
        pw.Font.ttf(await rootBundle.load('assets/fonts/$f'));
    return EvidencePdf(
      regular: await font('PlusJakartaSans-Regular.ttf'),
      bold: await font('PlusJakartaSans-Bold.ttf'),
    ).build(
      scan,
      pack,
      EvidenceExtras(
        chronology: _chronology.text,
        reporterName: _name.text,
        reporterContact: _contact.text,
        attachments: _attachments,
      ),
    );
  }

  Future<void> _pick() async {
    final files = await FilePicker.pickFiles(type: FileType.image);
    for (final f in files) {
      if (f.path == null || _attachments.length >= 5) continue;
      final bytes = await File(f.path!).readAsBytes();
      setState(() => _attachments.add((f.name, bytes)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    if (_preview) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Pratinjau bukti PDF'),
          leading: IconButton(
            tooltip: 'Kembali ke formulir',
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () => setState(() => _preview = false),
          ),
        ),
        body: PdfPreview(
          build: (_) => _build(),
          canChangePageFormat: false,
          canChangeOrientation: false,
          canDebug: false,
          pdfFileName: 'CekDulu-bukti-${widget.scanId}.pdf',
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Buat bukti PDF')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Semua isian opsional. PDF dibuat di HP Anda dan tidak dikirim ke server.',
              style: t.bodyMedium,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _chronology,
              minLines: 4,
              maxLines: 10,
              decoration: const InputDecoration(
                labelText: 'Kronologi singkat',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _name,
              decoration: const InputDecoration(
                labelText: 'Nama pelapor',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _contact,
              decoration: const InputDecoration(
                labelText: 'Kontak pelapor',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),
            Text('Lampiran screenshot (maks. 5)', style: t.titleMedium),
            for (final (i, (name, _)) in _attachments.indexed)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.image_rounded),
                title: Text(name, overflow: TextOverflow.ellipsis),
                trailing: IconButton(
                  tooltip: 'Hapus lampiran',
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => setState(() => _attachments.removeAt(i)),
                ),
              ),
            if (_attachments.length < 5)
              OutlinedButton.icon(
                icon: const Icon(Icons.add_photo_alternate_rounded),
                label: const Text('Tambah lampiran'),
                onPressed: _pick,
              ),
            const SizedBox(height: 16),
            const PrivacyNote(
              'Nomor ditulis lengkap di PDF karena dibutuhkan saat melapor. Bagikan hanya ke pihak resmi.',
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () => setState(() => _preview = true),
              child: const Text('Pratinjau PDF'),
            ),
          ],
        ),
      ),
    );
  }
}
