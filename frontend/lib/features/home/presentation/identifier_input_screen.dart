import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/rules/rules_providers.dart';
import '../../../core/ui/risk_widgets.dart';
import '../../../domain/entities/scan_input.dart';
import '../../ocr_review/presentation/entity_editor.dart';
import '../../../core/ui/kit.dart';

/// S-12 Ketik nomor: phone, bank account or e-wallet (PRD F-02 AC3–4, F-05).
class IdentifierInputScreen extends ConsumerWidget {
  const IdentifierInputScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pack = ref.watch(rulesPackProvider).value;
    return Scaffold(
      appBar: AppBar(title: const Text('Cek nomor HP / rekening')),
      body: SafeArea(
        child: pack == null
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: kPagePadding,
                children: [
                  EntityForm(
                    pack: pack,
                    kinds: const [
                      EditorKind.bankAccount,
                      EditorKind.phone,
                      EditorKind.ewallet,
                    ],
                    submitLabel: 'Periksa',
                    onSubmit: (e) => context.pushReplacement(
                      '/scan',
                      extra: ReviewedInput('', [e]),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Yang kami periksa',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Laporan komunitas CekDulu, pola nomor penipuan, dan kecocokan dengan modus yang dikenal.',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: kFieldGap),
                  const PrivacyNote(
                    'Nomor dicocokkan dengan laporan di CekDulu tanpa disimpan.',
                  ),
                ],
              ),
      ),
    );
  }
}
