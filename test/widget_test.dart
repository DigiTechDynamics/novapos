import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:novapos_android/main.dart';

void main() {
  testWidgets('NovaPOS smoke test', (WidgetTester tester) async {
    // Build our app with ProviderScope.
    await tester.pumpWidget(const ProviderScope(child: NovaPOSApp()));
    await tester.pumpAndSettle();

    // Verify that we are on the Login screen by finding 'NovaPOS' and 'Enter your PIN'.
    expect(find.text('NovaPOS'), findsOneWidget);
    expect(find.text('Enter your PIN to login'), findsOneWidget);
  });
}
