import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:padelhub/main.dart' as app;

import 'player_test.dart' show waitFor, iconAction;

// Supply spoken "Carbon control" through the device microphone after the cue.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Android recognizer filters the catalog from microphone audio', (
    tester,
  ) async {
    expect(const bool.fromEnvironment('EMULATORS'), isTrue);
    await app.main();
    final auth = FirebaseAuth.instance;
    final user = (await auth.createUserWithEmailAndPassword(
      email: 'voice${DateTime.now().microsecondsSinceEpoch}@example.test',
      password: 'ClubPractice2026',
    )).user!;
    await FirebaseFirestore.instance.collection('profiles').doc(user.uid).set({
      'birthdate': Timestamp.fromDate(DateTime(2000)),
    });
    final mic = iconAction('Voice search');
    await waitFor(tester, mic);
    if (const bool.fromEnvironment('TEST_CAMERA')) {
      await tester.tap(iconAction('Scan barcode'));
      await tester.pumpAndSettle();
      final box = find.widgetWithText(TextField, 'Search equipment');
      await waitFor(tester, box);
      expect(tester.widget<TextField>(box).controller!.text, 'PH1001');
      expect(iconAction('Add Carbon Control to cart'), findsOneWidget);
      debugPrint('Verified camera decode of PH1001');
    }
    await tester.ensureVisible(mic);
    await tester.tap(mic);
    final listening = iconAction('Stop listening');
    for (var i = 0; i < 100 && listening.evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      final error = find.textContaining('Voice search:');
      if (error.evaluate().isNotEmpty) fail(tester.widget<Text>(error).data!);
    }
    expect(listening, findsOneWidget);
    debugPrint('PADELHUB_MIC_READY');
    final box = find.widgetWithText(TextField, 'Search equipment');
    final end = DateTime.now().add(const Duration(seconds: 20));
    while (DateTime.now().isBefore(end)) {
      await tester.pump(const Duration(milliseconds: 200));
      final error = find.textContaining('Voice search:');
      if (error.evaluate().isNotEmpty) fail(tester.widget<Text>(error).data!);
      if (tester
          .widget<TextField>(box)
          .controller!
          .text
          .toLowerCase()
          .contains('carbon')) {
        break;
      }
    }
    expect(
      tester.widget<TextField>(box).controller!.text.toLowerCase(),
      contains('carbon'),
    );
    expect(iconAction('Add Carbon Control to cart'), findsOneWidget);
  });
}
