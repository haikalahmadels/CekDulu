import 'package:cekdulu/app/app.dart';
import 'package:cekdulu/features/home/application/health_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('home shows server connected when /health succeeds', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          healthProvider.overrideWith(
            (ref) async => {'status': 'ok', 'fake_externals': false},
          ),
        ],
        child: const CekDuluApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Terhubung · status ok'), findsOneWidget);
  });
}
