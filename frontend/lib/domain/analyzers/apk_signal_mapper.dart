import '../entities/apk_report.dart';
import '../entities/rules_pack.dart';
import '../entities/verdict.dart';

/// ApkReport → local signals (PRD §7.3 A). Pure Dart.
class ApkSignalMapper {
  const ApkSignalMapper(this.pack);

  final RulesPack pack;

  static const _permissionSignals = {
    'android.permission.RECEIVE_SMS': 'APK_SMS_RECEIVE',
    'android.permission.READ_SMS': 'APK_SMS_READ',
    'android.permission.SEND_SMS': 'APK_SMS_SEND',
    'android.permission.SYSTEM_ALERT_WINDOW': 'APK_OVERLAY',
    'android.permission.REQUEST_INSTALL_PACKAGES': 'APK_INSTALL_OTHERS',
    'android.permission.READ_CONTACTS': 'APK_CONTACTS',
    'android.permission.READ_PHONE_STATE': 'APK_PHONE_STATE',
    'android.permission.READ_CALL_LOG': 'APK_PHONE_STATE',
    'android.permission.RECEIVE_BOOT_COMPLETED': 'APK_BOOT',
  };

  static const _servicePermissionSignals = {
    'android.permission.BIND_ACCESSIBILITY_SERVICE': 'APK_ACCESSIBILITY',
    'android.permission.BIND_NOTIFICATION_LISTENER_SERVICE':
        'APK_NOTIF_LISTENER',
  };

  static final _doubleExtension = RegExp(
    r'\.(pdf|jpe?g|png|docx?|xlsx?|txt|mp4)\.apk$',
    caseSensitive: false,
  );
  static final _vowel = RegExp('[aeiouy]');

  List<Signal> map(ApkReport r) {
    final out = <String, Signal>{}; // one signal per code
    void add(String code, [Map<String, Object?> evidence = const {}]) =>
        out.putIfAbsent(code, () => Signal(code, evidence: evidence));

    final lure = _lure(r.originalName);
    if (lure != null) add('APK_DECEPTIVE_NAME', lure);

    if (!r.parseable) {
      add('APK_UNPARSEABLE');
      return out.values.toList();
    }

    for (final p in r.permissions) {
      final code = _permissionSignals[p];
      if (code != null) add(code, {'permission': p});
    }
    for (final s in r.services) {
      final code = _servicePermissionSignals[s.permission];
      if (code != null) add(code, {'component': s.name});
    }
    for (final rc in r.receivers) {
      if (rc.permission == 'android.permission.BIND_DEVICE_ADMIN') {
        add('APK_DEVICE_ADMIN', {'component': rc.name});
      }
    }
    if (r.targetSdk != null && r.targetSdk! < 23) {
      add('APK_LOW_TARGET_SDK', {'targetSdk': r.targetSdk});
    }
    if (r.packageName != null && isRandomPackage(r.packageName!)) {
      add('APK_RANDOM_PACKAGE', {'packageName': r.packageName});
    }
    final brand = _brandMismatch(r.label, r.packageName);
    if (brand != null) {
      add('APK_BRAND_MISMATCH', {
        'brand': brand,
        'label': r.label,
        'packageName': r.packageName,
      });
    }
    return out.values.toList();
  }

  Map<String, Object?>? _lure(String fileName) {
    final name = fileName.toLowerCase();
    for (final k in pack.lureKeywords) {
      if (name.contains(k)) {
        final modus = pack.lureModus[k];
        return {
          'fileName': fileName,
          'keyword': k,
          if (modus != null) 'modus': [modus],
        };
      }
    }
    if (_doubleExtension.hasMatch(name)) {
      return {'fileName': fileName, 'doubleExtension': true};
    }
    return null;
  }

  String? _brandMismatch(String? label, String? packageName) {
    if (label == null || packageName == null) return null;
    final l = label.toLowerCase();
    for (final b in pack.brands) {
      final named = b.keywords.any(
        (k) => RegExp('\\b${RegExp.escape(k)}\\b').hasMatch(l),
      );
      if (named && !b.officialPackages.contains(packageName)) return b.name;
    }
    return null;
  }

  /// True when every segment after the first is 3+ letters with no vowel
  /// (e.g. `com.xkqz.vbn`). Strict on purpose: `com.tokopedia.tkpd` passes.
  static bool isRandomPackage(String packageName) {
    final rest = packageName.toLowerCase().split('.').skip(1).toList();
    return rest.isNotEmpty &&
        rest.every((s) => s.length >= 3 && !_vowel.hasMatch(s));
  }
}
