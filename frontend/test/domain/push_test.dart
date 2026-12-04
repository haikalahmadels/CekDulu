import 'package:cekdulu/core/util/uuid.dart';
import 'package:cekdulu/features/guardian/application/push_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a tapped notification opens the screen for its type (API.md §15)', () {
    expect(routeForPush('guardian_alert'), '/guardian/alerts');
    expect(routeForPush('guardian_link_request'), '/guardian');
    expect(routeForPush('guardian_link_revoked'), '/guardian');
    expect(routeForPush(null), '/guardian');
  });

  test('device ids are v4 UUIDs; old base64 ids are not', () {
    final id = uuidV4();
    expect(isUuidV4(id), isTrue);
    expect(uuidV4(), isNot(id));
    expect(isUuidV4('q1Zx3fGhJk0LmNoPqRsTuVwX'), isFalse);
  });
}
