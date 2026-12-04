import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

/// Optional proof images with the explicit consent PRD F-13 AC1 requires.
class EvidencePicker extends StatelessWidget {
  const EvidencePicker({
    super.key,
    required this.paths,
    required this.consent,
    required this.onChanged,
    required this.onConsent,
    this.error,
  });

  static const max = 3;

  final List<String> paths;
  final bool consent;
  final ValueChanged<List<String>> onChanged;
  final ValueChanged<bool> onConsent;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Bukti (opsional, maks. $max gambar)', style: t.titleMedium),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final (i, p) in paths.indexed)
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.file(
                      File(p),
                      width: 84,
                      height: 84,
                      fit: BoxFit.cover,
                      semanticLabel: 'Bukti ${i + 1}',
                      errorBuilder: (_, _, _) => Container(
                        width: 84,
                        height: 84,
                        color: scheme.surfaceContainerLow,
                        child: const Icon(Icons.image_rounded),
                      ),
                    ),
                  ),
                  Positioned(
                    right: -6,
                    top: -6,
                    child: IconButton(
                      tooltip: 'Hapus gambar ${i + 1}',
                      style: IconButton.styleFrom(
                        backgroundColor: scheme.surface,
                      ),
                      icon: const Icon(Icons.close_rounded, size: 18),
                      onPressed: () => onChanged([...paths]..removeAt(i)),
                    ),
                  ),
                ],
              ),
            if (paths.length < max)
              Semantics(
                button: true,
                label: 'Tambah gambar bukti',
                excludeSemantics: true,
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () async {
                    final files = await FilePicker.pickFiles(
                      type: FileType.image,
                    );
                    final picked = [for (final f in files) ?f.path];
                    onChanged([...paths, ...picked].take(max).toList());
                  },
                  child: Container(
                    width: 84,
                    height: 84,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: scheme.outline, width: 1.5),
                    ),
                    child: Icon(
                      Icons.add_photo_alternate_rounded,
                      color: scheme.primary,
                    ),
                  ),
                ),
              ),
          ],
        ),
        if (paths.isNotEmpty)
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: consent,
            onChanged: (v) => onConsent(v ?? false),
            title: const Text(
              'Saya setuju bukti ini disimpan dan dilihat peninjau CekDulu, lalu dihapus 90 hari setelah ditinjau.',
            ),
            subtitle: error == null
                ? null
                : Text(
                    error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
          ),
      ],
    );
  }
}
