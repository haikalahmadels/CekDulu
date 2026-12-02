import 'rules_pack.dart';
import 'verdict.dart';

/// A phone, bank account or e-wallet number, already normalized (API.md §16).
class IdentifierRef {
  const IdentifierRef(this.type, this.normalized, {this.institution});

  /// phone, bankAccount or ewallet
  final EntityType type;

  /// e.g. "+6281234567890", "014:1234567890", "EW_DANA:+6281234567890"
  final String normalized;
  final Institution? institution;

  /// The number without the institution prefix, as sent to the server.
  String get number => normalized.contains(':')
      ? normalized.substring(normalized.indexOf(':') + 1)
      : normalized;

  String get apiType => switch (type) {
    EntityType.bankAccount => 'bank_account',
    EntityType.ewallet => 'ewallet',
    _ => 'phone',
  };

  String get masked => IdentifierNormalizer.mask(type, normalized);
}

/// Same rules as the PHP IdentifierNormalizer; both are tested against
/// tools/fixtures/identifier_normalization.json.
abstract final class IdentifierNormalizer {
  static String? phone(String value) {
    final plus = value.trimLeft().startsWith('+');
    final digits = value.replaceAll(RegExp(r'\D'), '');
    final e164 = plus
        ? digits
        : digits.startsWith('0')
        ? '62${digits.substring(1)}'
        : digits.startsWith('62')
        ? digits
        : digits.startsWith('8')
        ? '62$digits'
        : null;
    if (e164 == null || e164.length < 10 || e164.length > 15) return null;
    return '+$e164';
  }

  static IdentifierRef? normalize(
    EntityType type,
    String value, {
    Institution? institution,
  }) {
    switch (type) {
      case EntityType.phone:
        final p = phone(value);
        return p == null ? null : IdentifierRef(type, p);
      case EntityType.ewallet:
        final p = phone(value);
        if (p == null || institution == null) return null;
        return IdentifierRef(
          type,
          '${institution.code}:$p',
          institution: institution,
        );
      case EntityType.bankAccount:
        final digits = value.replaceAll(RegExp(r'\D'), '');
        if (institution == null || digits.isEmpty) return null;
        if ((institution.minLength != null &&
                digits.length < institution.minLength!) ||
            (institution.maxLength != null &&
                digits.length > institution.maxLength!)) {
          return null;
        }
        return IdentifierRef(
          type,
          '${institution.code}:$digits',
          institution: institution,
        );
      default:
        return null;
    }
  }

  static bool isForeign(String normalized) {
    final p = normalized.contains(':')
        ? normalized.substring(normalized.indexOf(':') + 1)
        : normalized;
    return p.startsWith('+') && !p.startsWith('+62');
  }

  /// 4+4 digits for phones (local format), 3+3 for accounts.
  static String mask(EntityType type, String normalized) {
    final v = normalized.contains(':')
        ? normalized.substring(normalized.indexOf(':') + 1)
        : normalized;
    if (type == EntityType.bankAccount) {
      return '${v.substring(0, 3)}****${v.substring(v.length - 3)}';
    }
    final local = v.startsWith('+62') ? '0${v.substring(3)}' : v;
    return '${local.substring(0, 4)}****${local.substring(local.length - 4)}';
  }
}
