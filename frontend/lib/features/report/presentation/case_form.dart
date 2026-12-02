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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Bukti (opsional, maks. $max gambar)', style: t.titleMedium),
        const SizedBox(height: 8),
        for (final (i, p) in paths.indexed)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.image_rounded),
            title: Text(
              p.split(RegExp(r'[\\/]')).last,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: IconButton(
              tooltip: 'Hapus gambar',
              icon: const Icon(Icons.close_rounded),
              onPressed: () => onChanged([...paths]..removeAt(i)),
            ),
          ),
        if (paths.length < max)
          OutlinedButton.icon(
            icon: const Icon(Icons.add_photo_alternate_rounded),
            label: const Text('Tambah gambar'),
            onPressed: () async {
              final files = await FilePicker.pickFiles(type: FileType.image);
              final picked = [for (final f in files) ?f.path];
              onChanged([...paths, ...picked].take(max).toList());
            },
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
