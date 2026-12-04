import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_error.dart';
import '../../../core/rules/rules_providers.dart';
import '../../../core/ui/format.dart';
import '../../../domain/entities/identifier.dart';
import '../../../domain/extraction/found_entity.dart';
import '../../auth/application/auth_controller.dart';
import '../../ocr_review/presentation/entity_editor.dart';
import '../data/report_api.dart';
import 'case_form.dart';
import '../../../core/ui/kit.dart';
import '../../../domain/entities/verdict.dart';

/// S-40 Formulir laporan (PRD F-13). [initial] is the number from a result screen.
class ReportFormScreen extends ConsumerStatefulWidget {
  const ReportFormScreen({super.key, this.initial});

  final IdentifierRef? initial;

  @override
  ConsumerState<ReportFormScreen> createState() => _ReportFormScreenState();
}

class _ReportFormScreenState extends ConsumerState<ReportFormScreen> {
  late IdentifierRef? _id = widget.initial;
  String? _modus;
  final _chronology = TextEditingController();
  DateTime? _date;
  List<String> _evidence = const [];
  bool _consent = false;
  bool _busy = false;
  ApiError? _error;

  @override
  void dispose() {
    _chronology.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_modus == null) {
        throw const ApiError(
          'VALIDATION_FAILED',
          'Pilih jenis penipuan.',
          fields: {
            'modus_code': ['Pilih jenis penipuan.'],
          },
        );
      }
      if (_evidence.isNotEmpty && !_consent) {
        throw const ApiError(
          'VALIDATION_FAILED',
          'Centang persetujuan.',
          fields: {
            'evidence_consent': ['Centang persetujuan untuk mengirim bukti.'],
          },
        );
      }
      final item = await ref
          .read(reportApiProvider)
          .submitReport(
            id: _id!,
            modusCode: _modus!,
            chronology: _chronology.text.trim(),
            incidentDate: _date,
            evidence: _evidence,
            consent: _consent,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Laporan terkirim: ${item.statusLabel}. Terima kasih sudah membantu.',
          ),
        ),
      );
      context.pushReplacement('/cases');
    } on ApiError catch (e) {
      setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pack = ref.watch(rulesPackProvider).value;
    final user = ref.watch(authProvider).value;
    final t = Theme.of(context).textTheme;
    if (pack == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    // PRD F-13 AC2: new accounts wait 24 hours.
    if (user != null &&
        !user.canReport &&
        user.canReportAt != null &&
        user.canReportAt!.isAfter(DateTime.now())) {
      return Scaffold(
        appBar: AppBar(title: const Text('Laporkan')),
        body: Padding(
          padding: const EdgeInsets.all(20),
          child: Text(
            'Untuk mencegah laporan palsu, akun baru bisa melapor 24 jam setelah dibuat — '
            'mulai ${formatDateTime(user.canReportAt!)}.',
            style: t.bodyLarge,
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Laporkan')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text('Yang dilaporkan', style: t.titleMedium),
            const SizedBox(height: 8),
            if (_id == null)
              EntityForm(
                pack: pack,
                kinds: const [
                  EditorKind.bankAccount,
                  EditorKind.phone,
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
              const SizedBox(height: 24),
              DropdownButtonFormField<String>(
                initialValue: _modus,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: 'Jenis penipuan *',
                  errorText: _error?.field('modus_code'),
                ),
                items: [
                  for (final m in pack.modus.values)
                    DropdownMenuItem(value: m.code, child: Text(m.title)),
                ],
                onChanged: (v) => setState(() => _modus = v),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _chronology,
                minLines: 4,
                maxLines: 10,
                maxLength: 2000,
                decoration: InputDecoration(
                  labelText: 'Ceritakan singkat kejadiannya *',
                  helperText: 'Minimal 20 karakter',
                  errorText: _error?.field('chronology'),
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                icon: const Icon(Icons.event_rounded),
                label: Text(
                  _date == null
                      ? 'Tanggal kejadian (opsional)'
                      : formatDateTime(_date!, time: false),
                ),
                onPressed: () async {
                  final now = DateTime.now();
                  final d = await showDatePicker(
                    context: context,
                    firstDate: DateTime(now.year - 2),
                    lastDate: now,
                    initialDate: _date ?? now,
                  );
                  if (d != null) setState(() => _date = d);
                },
              ),
              const SizedBox(height: 24),
              EvidencePicker(
                paths: _evidence,
                consent: _consent,
                error: _error?.field('evidence_consent'),
                onChanged: (p) => setState(() => _evidence = p),
                onConsent: (v) => setState(() => _consent = v),
              ),
              const SizedBox(height: 16),
              Text(
                'Laporan palsu dapat merugikan orang lain. Laporkan hanya yang benar-benar Anda alami.',
                style: t.bodySmall,
              ),
              if (_error != null && _error!.fields.isEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  _error!.message,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              if (_error?.field('identifier_value') case final msg?) ...[
                const SizedBox(height: 12),
                Text(
                  msg,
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
                child: Text(_busy ? 'Mengirim…' : 'Kirim laporan'),
              ),
            ]),
    );
  }
}
