import 'package:cekdulu/core/ui/kit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('initials use the first letter of the first two words', () {
    expect(initialsOf('Sri Wahyuni'), 'SW');
    expect(initialsOf('Nadia (demo)'), 'ND'); // brackets are not letters
    expect(initialsOf('  dimas  '), 'D');
    expect(initialsOf('Ibu Sumarni Rahayu'), 'IS');
    expect(initialsOf(''), '');
  });
}
