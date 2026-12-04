import 'package:cekdulu/core/ui/format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('shortenMiddle keeps the end of long subjects', () {
    expect(shortenMiddle('0812****7890'), '0812****7890');
    final s = shortenMiddle('Undangan_Pernikahan_Keluarga_Besar.apk');
    expect(s.length, 30);
    expect(s, endsWith('.apk'));
    expect(s, startsWith('Undangan_'));
    expect(s, contains('…'));
  });

  test('formatShortDateTime drops the year only within this year', () {
    final now = DateTime(2026, 12, 4);
    final t = DateTime(2026, 12, 4, 10, 12);
    expect(formatShortDateTime(t, now: now), '4 Des, 10.12');
    expect(
      formatShortDateTime(DateTime(2025, 1, 2, 9, 5), now: now),
      '2 Jan 2025, 09.05',
    );
  });
}
