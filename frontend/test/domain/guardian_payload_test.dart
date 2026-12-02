import 'dart:convert';

import 'package:cekdulu/domain/entities/verdict.dart';
import 'package:cekdulu/features/guardian/application/guardian_notifier.dart';
import 'package:flutter_test/flutter_test.dart';

ScanVerdict scan(Entity e, RiskLevel level, List<String> modus) {
  final v = EntityVerdict(
    entity: e,
    score: 90,
    level: level,
    confidence: Confidence.high,
    signals: const [],
    modusCodes: modus,
  );
  return ScanVerdict(
    id: 'x',
    overall: v,
    entities: [v],
    rulesVersion: 't',
    createdAt: DateTime.utc(2026, 12, 3, 8),
  );
}

void main() {
  test(
    'alert carries kind and level only, never the content (PRD F-14 AC5)',
    () {
      final p = guardianAlertPayload(
        scan(
          const Entity(EntityType.bankAccount, 'BCA:9990001234'),
          RiskLevel.danger,
          ['MOD_JUALBELI', 'MOD_OTP', 'MOD_APK_UNDANGAN'],
        ),
        inputType: 'text',
      )!;
      expect(p.keys, {
        'client_event_id',
        'scan_type',
        'level',
        'modus_codes',
        'occurred_at',
      });
      expect(p['scan_type'], 'identifier');
      expect(p['modus_codes'], ['MOD_JUALBELI', 'MOD_OTP']);
      expect(p['occurred_at'], '2026-12-03T08:00:00.000Z');
      expect(jsonEncode(p), isNot(contains('9990001234')));
      expect(
        p['client_event_id'],
        matches(
          RegExp(
            r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
          ),
        ),
      );
    },
  );

  test('scan type follows the input; safe results send nothing', () {
    String? type(EntityType t, String input) =>
        guardianAlertPayload(
              scan(Entity(t, 'v'), RiskLevel.caution, const []),
              inputType: input,
            )?['scan_type']
            as String?;
    expect(type(EntityType.apk, 'apk'), 'apk');
    expect(type(EntityType.url, 'text'), 'link');
    expect(type(EntityType.text, 'text'), 'text');
    expect(type(EntityType.url, 'image'), 'image');
    expect(
      guardianAlertPayload(
        scan(const Entity(EntityType.apk, 'a.apk'), RiskLevel.safe, const []),
        inputType: 'apk',
      ),
      isNull,
    );
  });
}
