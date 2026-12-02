import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../core/ui/risk_widgets.dart';
import '../../../domain/entities/scan_input.dart';

/// S-11 Tempel pesan atau link (PRD F-02).
class TextInputScreen extends StatefulWidget {
  const TextInputScreen({super.key});

  @override
  State<TextInputScreen> createState() => _TextInputScreenState();
}

class _TextInputScreenState extends State<TextInputScreen> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // PRD F-02 AC2: the clipboard is read only when the user taps.
  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data?.text case final text? when text.isNotEmpty) {
      setState(() => _controller.text = text);
    }
  }

  void _check() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    context.pushReplacement('/scan', extra: MessageInput(text));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tempel pesan atau link')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            OutlinedButton.icon(
              onPressed: _paste,
              icon: const Icon(Icons.content_paste_rounded),
              label: const Text('Tempel dari papan klip'),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _controller,
              minLines: 6,
              maxLines: 14,
              maxLength: 5000,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Isi pesan atau link',
                hintText:
                    'Contoh: Selamat! Anda mendapat hadiah. Klaim di bit.ly/…',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            const PrivacyNote(
              'Isi pesan diperiksa di HP Anda. Yang dikirim ke server hanya link-nya.',
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _controller.text.trim().isEmpty ? null : _check,
              child: const Text('Periksa'),
            ),
          ],
        ),
      ),
    );
  }
}
