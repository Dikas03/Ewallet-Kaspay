import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ewallet_app/main.dart';

void main() {
  testWidgets('EWalletApp renders smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: EWalletApp(),
      ),
    );
    expect(find.text('Kaspay'), findsWidgets);
  });
}
