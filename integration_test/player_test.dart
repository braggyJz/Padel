import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:padelhub/main.dart' as app;

Finder iconAction(String label) => find.byWidgetPredicate(
  (w) => w is IconButton && w.tooltip == label,
  description: 'Icon button: $label',
);

Future<void> waitFor(WidgetTester tester, Finder finder) async {
  final until = DateTime.now().add(const Duration(seconds: 45));
  while (finder.evaluate().isEmpty && DateTime.now().isBefore(until)) {
    await tester.pump(const Duration(milliseconds: 250));
  }
  expect(
    finder,
    findsWidgets,
    reason: tester
        .widgetList<Text>(find.byType(Text))
        .map((w) => w.data)
        .whereType<String>()
        .take(35)
        .join(' | '),
  );
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('registers a player and reserves seeded gear', (tester) async {
    expect(
      const bool.fromEnvironment('EMULATORS'),
      isTrue,
      reason: 'Run this scenario only against the local emulator suite.',
    );
    Future<void> tap(Finder f) async {
      await waitFor(tester, f);
      await Scrollable.ensureVisible(tester.element(f.first), alignment: 0.5);
      await tester.pump();
      await tester.tap(f.first);
      await tester.pump(const Duration(milliseconds: 350));
    }

    Future<void> enter(Finder f, String value) async {
      await waitFor(tester, f);
      await Scrollable.ensureVisible(tester.element(f.first), alignment: 0.5);
      await tester.pump();
      await tester.tap(f.first);
      await tester.pumpAndSettle();
      await tester.enterText(f.first, value);
      await tester.pump();
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump(const Duration(milliseconds: 300));
    }

    tester.testTextInput.register();
    addTearDown(tester.testTextInput.unregister);
    final stamp = DateTime.now().microsecondsSinceEpoch;
    final email = 'court$stamp@example.test';
    await app.main();
    await FirebaseAuth.instance.signOut();
    final register = find.text('New player? Create an account');
    await waitFor(tester, register);
    await tester.ensureVisible(register);
    await tester.tap(register);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, email);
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
    await tap(find.widgetWithText(ChoiceChip, 'Balls'));
    expect(iconAction('Add Carbon Control to cart'), findsNothing);
    await tap(find.widgetWithText(ChoiceChip, 'All gear'));
    for (final name in ['Carbon Control', 'Match Ball Trio']) {
      await enter(search, name);
      await tap(iconAction('Add $name to cart'));
    }
    await tap(find.text('Cart').last);
    await tap(iconAction('Increase quantity').first);
    await waitFor(tester, find.text('EGP 265'));
    await tap(find.text('Submit rental'));
    await waitFor(tester, find.textContaining('Your cart is empty'));
    await tap(find.text('My rentals').last);
    await waitFor(tester, find.text('Reserved'));
    expect(find.textContaining('2 × Carbon Control'), findsOneWidget);
    expect(find.textContaining('1 × Match Ball Trio'), findsOneWidget);
    await tap(iconAction('Sign out'));
    await enter(find.byType(TextField).first, email);
    await tap(find.text('Forgot password?'));
    await waitFor(tester, find.textContaining('Check your inbox'));
    await enter(find.byType(TextField).last, 'ClubPractice2026');
    await tap(find.text('Remember me'));
    await tap(find.text('Sign in'));
    await waitFor(tester, search);
    expect((await SharedPreferences.getInstance()).getBool('remember'), isTrue);

    const ownerEmail = String.fromEnvironment('TEST_OWNER_EMAIL');
    if (ownerEmail.isEmpty) return;
    debugPrint('Verified player cart, history, recovery and login');
    await tap(iconAction('Sign out'));
    await enter(find.byType(TextField).first, ownerEmail);
    await enter(
      find.byType(TextField).last,
      const String.fromEnvironment('TEST_OWNER_PASSWORD'),
    );
    await tap(find.text('Sign in'));
    await tap(find.text('Create category'));
    final category = 'Accessories $stamp';
    await enter(find.byType(TextField), category);
    await tap(find.text('Create'));
    await tap(find.text('Add equipment'));
    final name = 'Academy wristband $stamp';
    Finder field(String label) => find.widgetWithText(TextFormField, label);
    await enter(field('Equipment name'), name);
    await enter(field('Barcode'), 'A$stamp');
    await tap(find.widgetWithText(DropdownButtonFormField<String>, 'Category'));
    await tap(find.text(category).last);
    await enter(field('Daily price (EGP)'), '9.50');
    await enter(field('Units available now'), '5');
    await tap(find.text('Save equipment'));
    await tap(find.text(name));
    await enter(field('Daily price (EGP)'), '12.25');
    await enter(field('Units available now'), '6');
    await tap(find.text('Save equipment'));
    await waitFor(tester, find.textContaining('EGP 12.25 / day'));
    final tile = find.widgetWithText(ListTile, name);
    await tap(
      find.descendant(of: tile, matching: find.byType(PopupMenuButton<String>)),
    );
    await tap(find.text('Delete'));
    await tap(find.widgetWithText(FilledButton, 'Delete'));
    debugPrint('Verified inventory CRUD');
    await tap(find.text('Rentals').last);
    final rental = find.ancestor(
      of: find.text(email),
      matching: find.byType(Card),
    );
    await tap(
      find.descendant(of: rental, matching: find.text('Record pickup')),
    );
    await tap(
      find.descendant(of: rental, matching: find.text('Record return')),
    );
    await waitFor(
      tester,
      find.descendant(of: rental, matching: find.text('Returned')),
    );
    await tap(find.text('Reports').last);
    await waitFor(tester, find.text('Returned · 3 unit(s)').first);
    await waitFor(tester, find.text('Collected · 3 unit(s)').first);
    await tap(find.byIcon(Icons.event));
    await tap(find.byIcon(Icons.edit_outlined));
    await enter(find.byType(TextField), '01/01/2020');
    await tap(find.text('OK'));
    await waitFor(tester, find.text('No pickups or returns on this date.'));
    debugPrint('Verified rental processing and dated reports');
  });
}
