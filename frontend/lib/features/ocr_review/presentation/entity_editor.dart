import 'package:flutter/material.dart';

import '../../../domain/entities/identifier.dart';
import '../../../domain/entities/rules_pack.dart';
import '../../../domain/entities/verdict.dart';
import '../../../domain/extraction/found_entity.dart';
import '../../../core/ui/kit.dart';

enum EditorKind { link, phone, bankAccount, ewallet, lender }

const editorKindLabels = {
  EditorKind.link: 'Link',
  EditorKind.phone: 'Nomor HP',
  EditorKind.bankAccount: 'Nomor rekening',
  EditorKind.ewallet: 'E-wallet',
  EditorKind.lender: 'Nama pinjol / aplikasi',
};

/// Label of the value field. Differs from the kind label where the kind name
/// alone would repeat the institution picker above it ("E-wallet" twice).
const editorFieldLabels = {
  EditorKind.link: 'Link',
  EditorKind.phone: 'Nomor HP',
  EditorKind.bankAccount: 'Nomor rekening',
  EditorKind.ewallet: 'Nomor e-wallet',
  EditorKind.lender: 'Nama pinjol / aplikasi',
};

/// Builds one entity from a type, a value and (for accounts/e-wallets) an
/// institution. Returns an error message instead when the value is invalid.
(FoundEntity?, String?) buildEntity(
  EditorKind kind,
  String value,
  Institution? institution,
) {
  final v = value.trim();
  if (v.isEmpty) return (null, 'Isi dulu nilainya.');
  switch (kind) {
    case EditorKind.link:
      return (FoundLink(v), null);
    case EditorKind.lender:
      return (FoundLender(v), null);
    case EditorKind.phone:
      final ref = IdentifierNormalizer.normalize(EntityType.phone, v);
      return ref == null
          ? (null, 'Nomor HP diawali 08, 62, atau +62, 10–14 digit.')
          : (FoundIdentifier(ref), null);
    case EditorKind.bankAccount || EditorKind.ewallet:
      if (institution == null) {
        return (
          null,
          kind == EditorKind.ewallet ? 'Pilih e-wallet.' : 'Pilih bank.',
        );
      }
      final type = kind == EditorKind.ewallet
          ? EntityType.ewallet
          : EntityType.bankAccount;
      final ref = IdentifierNormalizer.normalize(
        type,
        v,
        institution: institution,
      );
      if (ref != null) return (FoundIdentifier(ref), null);
      final len = institution.minLength == institution.maxLength
          ? '${institution.minLength}'
          : '${institution.minLength}–${institution.maxLength}';
      return (
        null,
        kind == EditorKind.ewallet
            ? 'Nomor e-wallet berupa nomor HP (08…).'
            : 'Nomor rekening ${institution.shortName} terdiri dari $len digit.',
      );
  }
}

/// Type + institution + value form, used by the OCR review dialog and the
/// manual number screen (PRD F-02 AC3–4, F-06 AC3).
class EntityForm extends StatefulWidget {
  const EntityForm({
    super.key,
    required this.pack,
    required this.kinds,
    required this.onSubmit,
    this.initialKind,
    this.initialValue = '',
    this.initialInstitution,
    this.submitLabel = 'Simpan',
  });

  final RulesPack pack;
  final List<EditorKind> kinds;
  final void Function(FoundEntity entity) onSubmit;
  final EditorKind? initialKind;
  final String initialValue;
  final Institution? initialInstitution;
  final String submitLabel;

  @override
  State<EntityForm> createState() => _EntityFormState();
}

class _EntityFormState extends State<EntityForm> {
  late EditorKind _kind = widget.initialKind ?? widget.kinds.first;
  late Institution? _institution = widget.initialInstitution;
  late final _value = TextEditingController(text: widget.initialValue);
  String? _error;

  @override
  void dispose() {
    _value.dispose();
    super.dispose();
  }

  void _setKind(EditorKind k) => setState(() {
    _kind = k;
    _institution = null;
    _error = null;
  });

  /// Short names for the segmented row (three must fit 360 dp).
  static const _kindShort = {
    EditorKind.link: 'Link',
    EditorKind.phone: 'Nomor HP',
    EditorKind.bankAccount: 'Rekening',
    EditorKind.ewallet: 'E-wallet',
    EditorKind.lender: 'Pinjol',
  };

  void _submit() {
    final (entity, error) = buildEntity(_kind, _value.text, _institution);
    if (entity == null) {
      setState(() => _error = error);
      return;
    }
    widget.onSubmit(entity);
  }

  @override
  Widget build(BuildContext context) {
    final needsInstitution =
        _kind == EditorKind.bankAccount || _kind == EditorKind.ewallet;
    final institutions = widget.pack.institutions
        .where((i) => i.isBank == (_kind == EditorKind.bankAccount))
        .toList();
    final numeric = _kind != EditorKind.link && _kind != EditorKind.lender;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.kinds.length > 1) ...[
          // Up to three kinds fit one full-width segmented row (Cek nomor);
          // more (the OCR edit sheet) go in a dropdown. Chips wrapped unevenly.
          if (widget.kinds.length <= 3)
            SegmentedButton<EditorKind>(
              showSelectedIcon: false,
              segments: [
                for (final k in widget.kinds)
                  ButtonSegment(value: k, label: Text(_kindShort[k]!)),
              ],
              selected: {_kind},
              onSelectionChanged: (v) => _setKind(v.first),
            )
          else
            DropdownButtonFormField<EditorKind>(
              initialValue: _kind,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Jenis'),
              items: [
                for (final k in widget.kinds)
                  DropdownMenuItem(value: k, child: Text(editorKindLabels[k]!)),
              ],
              onChanged: (k) => _setKind(k!),
            ),
          const SizedBox(height: kFieldGap),
        ],
        if (needsInstitution) ...[
          DropdownButtonFormField<Institution>(
            key: ValueKey(_kind),
            initialValue: institutions.contains(_institution)
                ? _institution
                : null,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: _kind == EditorKind.ewallet
                  ? 'Pilih e-wallet'
                  : 'Pilih bank',
            ),
            items: [
              for (final i in institutions)
                DropdownMenuItem(value: i, child: Text(i.shortName)),
            ],
            onChanged: (i) => setState(() {
              _institution = i;
              _error = null;
            }),
          ),
          const SizedBox(height: kFieldGap),
        ],
        TextField(
          controller: _value,
          keyboardType: numeric ? TextInputType.phone : TextInputType.text,
          decoration: InputDecoration(
            labelText: editorFieldLabels[_kind],
            errorText: _error,
            errorMaxLines: 3,
          ),
          onSubmitted: (_) => _submit(),
        ),
        const SizedBox(height: kFieldGap),
        FilledButton(onPressed: _submit, child: Text(widget.submitLabel)),
      ],
    );
  }
}
