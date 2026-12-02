import 'dart:convert';
import 'dart:io';

import 'package:cekdulu/domain/analyzers/apk_signal_mapper.dart';
import 'package:cekdulu/domain/entities/apk_report.dart';
import 'package:cekdulu/domain/entities/rules_pack.dart';
import 'package:cekdulu/domain/entities/verdict.dart';
import 'package:cekdulu/domain/risk/risk_engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final pack = RulesPack.fromJson(
    jsonDecode(File('assets/rules/default_rules_pack.json').readAsStringSync())
        as Map<String, dynamic>,
  );
  final engine = RiskEngine(pack);
  final mapper = ApkSignalMapper(pack);
  const apk = Entity(EntityType.apk, 'x.apk');

  group('RiskEngine', () {
    test('no signals is safe with score 0', () {
      final v = engine.evaluate(apk, const []);
      expect(v.score, 0);
      expect(v.level, RiskLevel.safe);
      expect(v.modusCodes, isEmpty);
    });

    test('single weak signal stays safe: 100*(0.10) = 10', () {
      final v = engine.evaluate(apk, const [Signal('APK_BOOT')]);
      expect(v.score, 10);
      expect(v.level, RiskLevel.safe);
    });

    test('noisy-OR of two signals: 1-(1-.45)(1-.15) = 53 → caution', () {
      final v = engine.evaluate(apk, const [
        Signal('APK_SMS_RECEIVE'),
        Signal('APK_CONTACTS'),
      ]);
      expect(v.score, 53);
      expect(v.level, RiskLevel.caution);
    });

    test('combo fires on AND-of-OR and lands in danger', () {
      final v = engine.evaluate(apk, const [
        Signal('APK_SMS_READ'),
        Signal('APK_NOTIF_LISTENER'),
      ]);
      expect(v.signals.first.signal.code, 'COMBO_OTP_STEALER');
      expect(v.level, RiskLevel.danger);
    });

    test('combo needs every group', () {
      final v = engine.evaluate(apk, const [Signal('APK_SMS_READ')]);
      expect(
        v.signals.map((s) => s.signal.code),
        isNot(contains('COMBO_OTP_STEALER')),
      );
    });

    test('override forces at least override_min and sorts first', () {
      final v = engine.evaluate(apk, const [
        Signal('APK_BOOT'),
        Signal('APK_VT_MALICIOUS', source: SignalSource.server),
      ]);
      expect(v.score, greaterThanOrEqualTo(85));
      expect(v.level, RiskLevel.danger);
      expect(v.signals.first.signal.code, 'APK_VT_MALICIOUS');
    });

    test('unknown codes are ignored', () {
      final v = engine.evaluate(apk, const [Signal('NOT_A_RULE')]);
      expect(v.score, 0);
      expect(v.signals, isEmpty);
    });

    test('confidence reflects sources', () {
      expect(engine.evaluate(apk, const []).confidence, Confidence.medium);
      expect(
        engine.evaluate(apk, const [], onlineChecked: true).confidence,
        Confidence.high,
      );
      expect(
        engine
            .evaluate(apk, const [], onlineChecked: true, failedSources: ['vt'])
            .confidence,
        Confidence.medium,
      );
      expect(
        engine.evaluate(apk, const [], minimalData: true).confidence,
        Confidence.low,
      );
    });
  });

  group('ApkSignalMapper', () {
    ApkReport report({
      String name = 'app.apk',
      bool parseable = true,
      String? pkg = 'com.example.app',
      String? label = 'Example',
      int? targetSdk = 34,
      List<String> perms = const [],
      List<ApkComponent> services = const [],
      List<ApkComponent> receivers = const [],
    }) => ApkReport(
      parseable: parseable,
      originalName: name,
      sizeBytes: 1,
      sha256: 'x',
      packageName: pkg,
      label: label,
      targetSdk: targetSdk,
      permissions: perms,
      services: services,
      receivers: receivers,
    );

    Set<String> codes(ApkReport r) => {for (final s in mapper.map(r)) s.code};

    test('benign app yields no signals', () {
      expect(codes(report()), isEmpty);
    });

    test('fake wedding invitation APK is danger with undangan modus', () {
      final r = report(
        name: 'Undangan_Pernikahan.apk',
        pkg: 'com.xkqz.vbn',
        perms: const [
          'android.permission.RECEIVE_SMS',
          'android.permission.READ_SMS',
          'android.permission.INTERNET',
        ],
        services: const [
          ApkComponent('a.S', 'android.permission.BIND_ACCESSIBILITY_SERVICE'),
        ],
      );
      final v = engine.evaluate(apk, mapper.map(r));
      expect(v.level, RiskLevel.danger);
      expect(v.modusCodes.first, 'MOD_APK_UNDANGAN');
      expect(
        v.signals.map((s) => s.signal.code),
        containsAll([
          'COMBO_OTP_STEALER',
          'COMBO_LURE_APK',
          'APK_RANDOM_PACKAGE',
        ]),
      );
    });

    test('lure keyword picks its own modus', () {
      final s = mapper.map(report(name: 'Resi_JNT.apk')).single;
      expect(s.code, 'APK_DECEPTIVE_NAME');
      expect(s.evidence['modus'], ['MOD_APK_KURIR']);
    });

    test('double extension is deceptive', () {
      expect(codes(report(name: 'scan.pdf.apk')), {'APK_DECEPTIVE_NAME'});
    });

    test(
      'unparseable file: only unparseable (+ name) and at least caution',
      () {
        final r = report(name: 'surat_tilang.apk', parseable: false, pkg: null);
        expect(codes(r), {'APK_UNPARSEABLE', 'APK_DECEPTIVE_NAME'});
        expect(
          engine.evaluate(apk, mapper.map(r)).level,
          isNot(RiskLevel.safe),
        );
      },
    );

    test('device admin receiver and low target SDK', () {
      final r = report(
        targetSdk: 22,
        receivers: const [
          ApkComponent('a.R', 'android.permission.BIND_DEVICE_ADMIN'),
        ],
      );
      expect(codes(r), {'APK_DEVICE_ADMIN', 'APK_LOW_TARGET_SDK'});
    });

    test('brand mismatch only when package is not official', () {
      expect(codes(report(label: 'BCA Mobile', pkg: 'com.bca')), isEmpty);
      expect(codes(report(label: 'BCA Mobile', pkg: 'com.bca.update')), {
        'APK_BRAND_MISMATCH',
      });
      // "bri" inside another word is not the brand.
      expect(codes(report(label: 'Fabric Shop')), isEmpty);
    });

    test('random package heuristic', () {
      expect(ApkSignalMapper.isRandomPackage('com.xkqz.vbn'), isTrue);
      expect(ApkSignalMapper.isRandomPackage('com.tokopedia.tkpd'), isFalse);
      expect(ApkSignalMapper.isRandomPackage('com.bca'), isFalse);
    });
  });
}
