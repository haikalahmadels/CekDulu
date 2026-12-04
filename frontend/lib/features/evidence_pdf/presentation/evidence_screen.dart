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
import '../../../core/ui/kit.dart';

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
            Row(
              children: [
                const _PaperThumb(),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    'PDF berisi hasil, temuan, waktu pemeriksaan, dan sidik file. Siap dibawa ke bank atau kanal resmi. Semua isian di bawah boleh dikosongkan.',
                    style: t.bodyMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _chronology,
              minLines: 4,
              maxLines: 10,
              decoration: const InputDecoration(
                labelText: 'Kronologi singkat',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Nama pelapor'),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _contact,
              decoration: const InputDecoration(labelText: 'Kontak pelapor'),
            ),
            const SizedBox(height: 20),
            const SectionTitle('Lampiran screenshot (maks. 5)', top: 0),
            for (final (i, (name, _)) in _attachments.indexed)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const IconTile(Icons.image_rounded),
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
          ],
        ),
      ),
      bottomNavigationBar: BottomActions([
        FilledButton.icon(
          icon: const Icon(Icons.picture_as_pdf_rounded),
          onPressed: () => setState(() => _preview = true),
          label: const Text('Pratinjau PDF'),
        ),
      ]),
    );
  }
}

/// Small sheet-of-paper picture: shows what the PDF is before it is made.
class _PaperThumb extends StatelessWidget {
  const _PaperThumb();

  @override
  Widget build(BuildContext context) {
    Widget line(double w, [Color c = const Color(0xFFE2E2E2)]) => Container(
      width: w,
      height: 6,
      margin: const EdgeInsets.only(top: 6),
      decoration: BoxDecoration(
        color: c,
        borderRadius: BorderRadius.circular(3),
      ),
    );
    return ExcludeSemantics(
      child: Container(
        width: 96,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: const Color(0xFFD6D6D6)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x1F000000),
              blurRadius: 8,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            line(60, const Color(0xFF111814)),
            line(40, const Color(0xFFD93025)),
            line(70),
            line(56),
            line(66),
            const SizedBox(height: 6),
            line(48),
            line(62),
          ],
        ),
      ),
    );
  }
}
