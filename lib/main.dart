import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:material_ui/material_ui.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'auth/session.dart';
import 'core/ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const explicitProject = String.fromEnvironment('PROJECT_ID');
  const emulator =
      bool.fromEnvironment('EMULATORS') ||
      (kDebugMode && explicitProject == '');
  const project = explicitProject != ''
      ? explicitProject
      : (emulator ? 'demo-padelhub' : '');
  String? problem;
  try {
    if (project.isEmpty) {
      throw StateError(
        'Supply your Firebase configuration or start the local Firebase emulators. See README.md.',
      );
    }
    if (emulator) {
      await Firebase.initializeApp(name: '[DEFAULT]', demoProjectId: project);
      const host = String.fromEnvironment(
        'EMULATOR_HOST',
        defaultValue: '10.0.2.2',
      );
      await FirebaseAuth.instance.useAuthEmulator(
        host,
        9099,
        automaticHostMapping: false,
      );
      FirebaseFirestore.instance.useFirestoreEmulator(
        host,
        8080,
        automaticHostMapping: false,
      );
      FirebaseFunctions.instance.useFunctionsEmulator(
        host,
        5001,
        automaticHostMapping: false,
      );
    } else {
      await Firebase.initializeApp(
        options: const FirebaseOptions(
          apiKey: String.fromEnvironment('API_KEY'),
          appId: String.fromEnvironment('APP_ID'),
          messagingSenderId: String.fromEnvironment('SENDER_ID'),
          projectId: project,
        ),
      );
    }
    final prefs = await SharedPreferences.getInstance();
    if (!(prefs.getBool('remember') ?? false)) {
      await FirebaseAuth.instance.signOut();
    }
  } catch (e) {
    problem = e.toString();
  }
  runApp(
    MaterialApp(
      title: 'PadelHub',
      debugShowCheckedModeBanner: false,
      theme: clubTheme(),
      home: problem == null
          ? const Session()
          : Scaffold(
              body: SafeArea(
                child: MessagePanel(
                  'PadelHub setup\n\n$problem',
                  icon: Icons.settings,
                ),
              ),
            ),
    ),
  );
}
