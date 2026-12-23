import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:padelhub/main.dart' as app;

Future<void> waitFor(WidgetTester tester, Finder finder) async {
  final until = DateTime.now().add(const Duration(seconds: 45));
  while (finder.evaluate().isEmpty && DateTime.now().isBefore(until)) {
    await tester.pump(const Duration(milliseconds: 250));
  }
  expect(finder, findsWidgets);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('registers a player and reserves seeded gear', (tester) async {
    expect(
      const bool.fromEnvironment('EMULATORS'),
      isTrue,
      reason: 'Run this scenario only against the local emulator suite.',
    );
    await app.main();
    await FirebaseAuth.instance.signOut();
    final register = find.text('New player? Create an account');
    await waitFor(tester, register);
    await tester.ensureVisible(register);
    await tester.tap(register);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextField).first,
      'court${DateTime.now().microsecondsSinceEpoch}@example.test',
    );
    await tester.enterText(find.byType(TextField).last, 'ClubPractice2026');
    FocusManager.instance.primaryFocus?.unfocus();
    final create = find.text('Create account');
    await tester.ensureVisible(create);
    await tester.tap(create);
    final birthday = find.text('Choose birthdate');
    await waitFor(tester, birthday);
    await tester.tap(birthday);
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    final search = find.widgetWithText(TextField, 'Search equipment');
    await waitFor(tester, search);
    await tester.enterText(search, 'Carbon Control');
    FocusManager.instance.primaryFocus?.unfocus();
    final add = find.byTooltip('Add Carbon Control to cart');
    await waitFor(tester, add);
    await tester.ensureVisible(add);
    await tester.tap(add);
    await tester.pump();
    await tester.tap(find.text('Cart').last);
    final submit = find.text('Submit rental');
    await waitFor(tester, submit);
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await waitFor(tester, find.textContaining('Your cart is empty'));
    await tester.tap(find.text('My rentals').last);
    await waitFor(tester, find.text('Reserved'));
    expect(find.textContaining('1 × Carbon Control'), findsOneWidget);
  });
}
