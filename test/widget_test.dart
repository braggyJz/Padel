import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:padelhub/core/ui.dart';
import 'package:padelhub/rentals/cart.dart';
import 'package:padelhub/auth/session.dart';

void main() {
  test('multi-product totals, days, removal and retry reference', () {
    final cart = Cart();
    cart.change('a', 2);
    cart.change('b', 3);
    cart.duration(2);
    expect(cart.total({'a': 12000, 'b': 2500}), 63000);
    final key = cart.key;
    expect(cart.key, key);
    cart.change('b', 0);
    expect(cart.total({'a': 12000}), 48000);
    expect(cart.key, isNot(key));
    cart.clear();
    expect(cart.quantities, isEmpty);
    expect(cart.days, 1);
    cart.dispose();
  });
  testWidgets('login and registration modes expose the right actions', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(theme: clubTheme(), home: const Login()),
    );
    expect(find.text('Remember me'), findsOneWidget);
    expect(find.text('Forgot password?'), findsOneWidget);
    await tester.tap(find.text('New player? Create an account'));
    await tester.pumpAndSettle();
    expect(find.text('Create account'), findsOneWidget);
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Enter a valid email'), findsOneWidget);
  });
}
