import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_error.dart';
import '../../../core/rules/rules_providers.dart';
import '../../../domain/entities/identifier.dart';
import '../../../domain/extraction/found_entity.dart';
import '../../ocr_review/presentation/entity_editor.dart';
import '../data/report_api.dart';
import 'case_form.dart';
import '../../../core/ui/kit.dart';
import '../../../domain/entities/verdict.dart';

/// S-43 Formulir sanggahan: "this number is mine and was reported by mistake".
class DisputeFormScreen extends ConsumerStatefulWidget {
  const DisputeFormScreen({super.key, this.initial});

  final IdentifierRef? initial;

  @override
  ConsumerState<DisputeFormScreen> createState() => _DisputeFormScreenState();
}

class _DisputeFormScreenState extends ConsumerState<DisputeFormScreen> {
  late IdentifierRef? _id = widget.initial;
  final _reason = TextEditingController();
  final _contact = TextEditingController();
  List<String> _evidence = const [];
  bool _consent = false;
  bool _busy = false;
  ApiError? _error;

  @override
  void dispose() {
    _reason.dispose();
    _contact.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_evidence.isNotEmpty && !_consent) {
        throw const ApiError(
          'VALIDATION_FAILED',
          'Centang persetujuan.',
          fields: {
            'evidence_consent': ['Centang persetujuan untuk mengirim bukti.'],
          },
        );
      }
      await ref
          .read(reportApiProvider)
          .submitDispute(
            id: _id!,
            reason: _reason.text.trim(),
            contactNote: _contact.text.trim(),
            evidence: _evidence,
            consent: _consent,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Sanggahan terkirim. Nomor ini sekarang berstatus "sedang ditinjau".',
          ),
        ),
      );
      context.pushReplacement('/cases?tab=1');
    } on ApiError catch (e) {
      setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pack = ref.watch(rulesPackProvider).value;
    final t = Theme.of(context).textTheme;
    if (pack == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Ajukan sanggahan')),
      body: SafeArea(
        child: ListView(
          padding: kPagePadding,
          children: [
            Text(
              'Nomor Anda dilaporkan, padahal tidak dipakai untuk menipu? Ajukan sanggahan. '
              'Selama ditinjau, nomor tidak akan ditandai "terverifikasi".',
              style: t.bodyMedium,
            ),
            const SizedBox(height: kFieldGap),
            if (_id == null)
              EntityForm(
                pack: pack,
                kinds: const [
                  EditorKind.phone,
                  EditorKind.bankAccount,
                  EditorKind.ewallet,
                ],
                submitLabel: 'Pakai nomor ini',
                onSubmit: (e) =>
                    setState(() => _id = (e as FoundIdentifier).ref),
              )
            else
              Card(
                child: ListTile(
                  leading: IconTile(
                    _id!.type == EntityType.phone
                        ? Icons.phone_rounded
                        : Icons.account_balance_rounded,
                  ),
                  title: Text(_id!.masked),
                  subtitle: Text(_id!.institution?.shortName ?? 'Nomor HP'),
                  trailing: IconButton(
                    tooltip: 'Ganti nomor',
                    icon: const Icon(Icons.edit_rounded),
                    onPressed: () => setState(() => _id = null),
                  ),
                ),
              ),
            if (_id != null) ...[
              const SizedBox(height: kFieldGap),
              TextField(
                controller: _reason,
                minLines: 4,
                maxLines: 10,
                maxLength: 2000,
                decoration: InputDecoration(
                  labelText: 'Alasan *',
                  helperText: 'Minimal 20 karakter',
                  errorText: _error?.field('reason'),
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: kFieldGap),
              TextField(
                controller: _contact,
                maxLength: 255,
                decoration: const InputDecoration(
                  labelText: 'Kontak untuk peninjau (opsional)',
                ),
              ),
              const SizedBox(height: kFieldGap),
              EvidencePicker(
                paths: _evidence,
                consent: _consent,
                error: _error?.field('evidence_consent'),
                onChanged: (p) => setState(() => _evidence = p),
                onConsent: (v) => setState(() => _consent = v),
              ),
              if (_error != null && _error!.fields.isEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  _error!.message,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ],
        ),
      ),
      bottomNavigationBar: _id == null
          ? null
          : BottomActions([
              FilledButton(
                onPressed: _busy ? null : _submit,
                child: Text(_busy ? 'Mengirim…' : 'Kirim sanggahan'),
              ),
            ]),
    );
  }
}
