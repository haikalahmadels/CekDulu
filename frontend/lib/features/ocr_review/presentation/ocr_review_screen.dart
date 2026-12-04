import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/rules/rules_providers.dart';
import '../../../core/ui/risk_widgets.dart';
import '../../../domain/entities/scan_input.dart';
import '../../../domain/entities/verdict.dart';
import '../../../domain/extraction/found_entity.dart';
import 'entity_editor.dart';
import '../../../core/ui/kit.dart';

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
    final canCheck = !(_entities.isEmpty && widget.text.trim().isEmpty);
    return Scaffold(
      appBar: AppBar(title: const Text('Periksa hasil baca')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            IllustrationCard(
              icon: Icons.image_search_rounded,
              color: const Color(0xFF1F65B5),
              tint: const Color(0xFFE6F1FF),
              title: _entities.isEmpty
                  ? 'Belum ada yang terbaca'
                  : 'Kami menemukan ${_entities.length} hal',
              subtitle: 'Tulisan di gambar bisa salah terbaca. Ketuk untuk mengubah, atau hapus yang salah.',
            ),
            const SizedBox(height: 16),
            if (_entities.isEmpty)
              Text(
                'Belum ada link, nomor, atau nama pinjol yang terbaca. Tambahkan sendiri bila ada.',
                style: t.bodyMedium,
              )
            else
              MenuGroup([
                for (final (i, e) in _entities.indexed)
                  ListTile(
                    leading: IconTile(switch (_describe(e).$3) {
                      EditorKind.link => Icons.link_rounded,
                      EditorKind.lender => Icons.storefront_rounded,
                      EditorKind.phone => Icons.phone_rounded,
                      _ => Icons.account_balance_rounded,
                    }),
                    title: Text(_describe(e).$2),
                    subtitle: Text(_describe(e).$1),
                    onTap: () => _edit(index: i),
                    trailing: IconButton(
                      tooltip: 'Hapus',
                      icon: const Icon(Icons.delete_outline_rounded),
                      onPressed: () => setState(() => _entities.removeAt(i)),
                    ),
                  ),
              ]),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => _edit(),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Tambah'),
              ),
            ),
            const SizedBox(height: 8),
            Card(
              clipBehavior: Clip.antiAlias,
              child: ExpansionTile(
                title: const Text('Tulisan yang terbaca'),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                children: [SelectableText(widget.text, style: t.bodySmall)],
              ),
            ),
            const SizedBox(height: 16),
            const PrivacyNote(
              'Gambar dibaca di HP Anda dan sudah dihapus. Yang dikirim ke server hanya link dan nomor di atas.',
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomActions([
        FilledButton.icon(
          icon: const Icon(Icons.search_rounded),
          onPressed: canCheck
              ? () => context.pushReplacement(
                  '/scan',
                  extra: ReviewedInput(widget.text, _entities),
                )
              : null,
          label: Text(
            _entities.isEmpty ? 'Periksa' : 'Periksa ${_entities.length} item',
          ),
        ),
      ]),
    );
  }
}
