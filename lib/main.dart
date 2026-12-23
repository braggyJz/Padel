import 'package:material_ui/material_ui.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'auth/session.dart';
import 'core/ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const emulator = bool.fromEnvironment('EMULATORS');
  const explicitProject = String.fromEnvironment('PROJECT_ID');
  const project = String.fromEnvironment(
    'PROJECT_ID',
    defaultValue: 'padel-pro-4735c',
  );
  String? problem;
  try {
    if (emulator) {
      final demoProject = explicitProject.isNotEmpty
          ? explicitProject
          : 'demo-padelhub';
      await Firebase.initializeApp(
        name: '[DEFAULT]',
        demoProjectId: demoProject,
      );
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
    } else {
      await Firebase.initializeApp(
        options: const FirebaseOptions(
          apiKey: String.fromEnvironment(
            'API_KEY',
            defaultValue: 'AIzaSyBfIcIysSdEBpw_XkqZJwp3VU3x6OmrVx8',
          ),
          appId: String.fromEnvironment(
            'APP_ID',
            defaultValue: '1:887616638284:android:0d029a2c39a3d603a253e9',
          ),
          messagingSenderId: String.fromEnvironment(
            'SENDER_ID',
            defaultValue: '887616638284',
          ),
          projectId: project,
          storageBucket: String.fromEnvironment(
            'STORAGE_BUCKET',
            defaultValue: 'padel-pro-4735c.firebasestorage.app',
          ),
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
      scrollBehavior: const _NoStretchScrollBehavior(),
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

class _NoStretchScrollBehavior extends MaterialScrollBehavior {
  const _NoStretchScrollBehavior();
  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => child;
}
