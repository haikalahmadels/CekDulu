import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/rules/rules_providers.dart';
import '../../../core/ui/risk_widgets.dart';
import '../../../domain/entities/scan_input.dart';
import '../../../domain/entities/verdict.dart';
import '../../../domain/extraction/found_entity.dart';
import 'entity_editor.dart';

/// S-14: OCR can misread, so the user confirms what gets checked (PRD F-06 AC3).
class OcrReviewScreen extends ConsumerStatefulWidget {
  const OcrReviewScreen({
    super.key,
    required this.text,
    required this.entities,
  });

  final String text;
  final List<FoundEntity> entities;

  @override
  ConsumerState<OcrReviewScreen> createState() => _OcrReviewScreenState();
}

class _OcrReviewScreenState extends ConsumerState<OcrReviewScreen> {
  late final _entities = [...widget.entities];

  /// Numbers as people write them: 0812… instead of +62812….
  static String _local(String n) =>
      n.startsWith('+62') ? '0${n.substring(3)}' : n;

  (String, String, EditorKind) _describe(FoundEntity e) => switch (e) {
    FoundLink(:final url) => ('Link', url, EditorKind.link),
    FoundLender(:final name) => (
      'Nama pinjol / aplikasi',
      name,
      EditorKind.lender,
    ),
    FoundIdentifier(:final ref) => switch (ref.type) {
      EntityType.bankAccount => (
        'Rekening ${ref.institution?.shortName ?? ''}',
        ref.number,
        EditorKind.bankAccount,
      ),
      EntityType.ewallet => (
        ref.institution?.shortName ?? 'E-wallet',
        _local(ref.number),
        EditorKind.ewallet,
      ),
      _ => ('Nomor HP', _local(ref.number), EditorKind.phone),
    },
  };

  Future<void> _edit({int? index}) async {
    final pack = await ref.read(rulesPackProvider.future);
    if (!mounted) return;
    final current = index == null ? null : _entities[index];
    final described = current == null ? null : _describe(current);
    final result = await showModalBottomSheet<FoundEntity>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          20 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          child: EntityForm(
            pack: pack,
            kinds: EditorKind.values,
            initialKind: described?.$3,
            initialValue: described?.$2 ?? '',
            initialInstitution: current is FoundIdentifier
                ? current.ref.institution
                : null,
            submitLabel: index == null ? 'Tambah' : 'Simpan',
            onSubmit: (e) => Navigator.pop(context, e),
          ),
        ),
      ),
    );
    if (result == null) return;
    setState(
      () => index == null ? _entities.add(result) : _entities[index] = result,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Periksa hasil baca gambar')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Tulisan di gambar bisa salah terbaca. Periksa daftar ini, lalu ubah, hapus, atau tambahkan bila perlu.',
              style: t.bodyLarge,
            ),
            const SizedBox(height: 16),
            if (_entities.isEmpty)
              Text(
                'Belum ada link, nomor, atau nama pinjol yang terbaca. Tambahkan sendiri bila ada.',
                style: t.bodyMedium,
              ),
            for (final (i, e) in _entities.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: ListTile(
                    title: Text(_describe(e).$2),
                    subtitle: Text(_describe(e).$1),
                    onTap: () => _edit(index: i),
                    trailing: IconButton(
                      tooltip: 'Hapus',
                      icon: const Icon(Icons.delete_outline_rounded),
                      onPressed: () => setState(() => _entities.removeAt(i)),
                    ),
                  ),
                ),
              ),
            OutlinedButton.icon(
              onPressed: () => _edit(),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Tambah'),
            ),
            const SizedBox(height: 16),
            ExpansionTile(
              title: const Text('Tulisan yang terbaca'),
              tilePadding: EdgeInsets.zero,
              children: [SelectableText(widget.text, style: t.bodySmall)],
            ),
            const SizedBox(height: 8),
            const PrivacyNote(
              'Gambar dibaca di HP Anda dan sudah dihapus. Yang dikirim ke server hanya link dan nomor di atas.',
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _entities.isEmpty && widget.text.trim().isEmpty
                  ? null
                  : () => context.pushReplacement(
                      '/scan',
                      extra: ReviewedInput(widget.text, _entities),
                    ),
              child: const Text('Periksa'),
            ),
          ],
        ),
      ),
    );
  }
}
