import 'package:material_ui/material_ui.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/ui.dart';
import '../home.dart';

class Session extends StatelessWidget {
  const Session({super.key});
  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(
    stream: FirebaseAuth.instance.authStateChanges(),
    builder: (c, s) {
      if (s.hasError) return Scaffold(body: MessagePanel(s.error.toString()));
      if (s.connectionState == ConnectionState.waiting) {
        return const Scaffold(body: LoadingCards());
      }
      final user = s.data;
      return user == null
          ? const Login()
          : ProfileGate(key: ValueKey(user.uid), user: user);
    },
  );
}

class Login extends StatefulWidget {
  const Login({super.key});
  @override
  State<Login> createState() => _LoginState();
}

class _LoginState extends State<Login> {
  final email = TextEditingController(), password = TextEditingController();
  bool signup = false, remember = false, busy = false, visible = false;
  String? error;
  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> submit({bool reset = false}) async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final address = email.text.trim();
      if (!address.contains('@')) {
        throw const FormatException('Enter a valid email address.');
      }
      final auth = FirebaseAuth.instance;
      if (reset) {
        await auth.sendPasswordResetEmail(email: address);
        if (mounted) {
          notice(context, 'Check your inbox for the password reset link.');
        }
      } else {
        if (password.text.length < 6) {
          throw const FormatException(
            'Enter a password of at least six characters.',
          );
        }
        await (await SharedPreferences.getInstance()).setBool(
          'remember',
          remember,
        );
        if (signup) {
          await auth.createUserWithEmailAndPassword(
            email: address,
            password: password.text,
          );
        } else {
          await auth.signInWithEmailAndPassword(
            email: address,
            password: password.text,
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => error = e is FirebaseAuthException ? e.message : e.toString(),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  height: 158,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: ink,
                    borderRadius: BorderRadius.circular(26),
                  ),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Padding(
                          padding: EdgeInsets.all(18),
                          child: Text(
                            'Padel\nHub.',
                            style: TextStyle(
                              color: lime,
                              fontSize: 44,
                              height: .92,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -3,
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Image.asset(
                          'assets/gear/racket.jpg',
                          height: 158,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ],
                  ),
                ),
                Heading(
                  'Club access',
                  signup ? 'Join the club' : 'Welcome back',
                ),
                TextField(
                  controller: email,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  decoration: const InputDecoration(labelText: 'Email address'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: password,
                  obscureText: !visible,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    suffixIcon: IconButton(
                      tooltip: 'Show or hide password',
                      onPressed: () => setState(() => visible = !visible),
                      icon: Icon(
                        visible ? Icons.visibility_off : Icons.visibility,
                      ),
                    ),
                  ),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Remember me'),
                  value: remember,
                  onChanged: busy ? null : (v) => setState(() => remember = v!),
                ),
                if (error != null)
                  Text(
                    error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                FilledButton(
                  onPressed: busy ? null : () => submit(),
                  child: Text(
                    busy
                        ? 'Please wait…'
                        : signup
                        ? 'Create account'
                        : 'Sign in',
                  ),
                ),
                if (!signup)
                  TextButton(
                    onPressed: busy ? null : () => submit(reset: true),
                    child: const Text('Forgot password?'),
                  ),
                TextButton(
                  onPressed: busy
                      ? null
                      : () => setState(() {
                          signup = !signup;
                          error = null;
                        }),
                  child: Text(
                    signup
                        ? 'Already a member? Sign in'
                        : 'New player? Create an account',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class ProfileGate extends StatefulWidget {
  final User user;
  const ProfileGate({super.key, required this.user});
  @override
  State<ProfileGate> createState() => _ProfileGateState();
}

class _ProfileGateState extends State<ProfileGate> {
  late final role = widget.user.getIdTokenResult();
  late final profile = db.collection('profiles').doc(widget.user.uid);
  late final profileChanges = profile.snapshots();
  late final ownerDoc = db
      .collection('owners')
      .doc(widget.user.uid)
      .snapshots();
  bool saving = false;
  Future<void> birthday() async {
    final today = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime(today.year - 18),
      firstDate: DateTime(1900),
      lastDate: today,
    );
    if (date == null || !mounted) return;
    setState(() => saving = true);
    try {
      await profile.set({'birthdate': Timestamp.fromDate(date)});
    } catch (e) {
      if (mounted) notice(context, e.toString());
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: role,
    builder: (c, r) => StreamBuilder(
      stream: profileChanges,
      builder: (c, p) => StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: ownerDoc,
        builder: (c, o) {
          final error = r.error ?? p.error ?? o.error;
          if (error != null) {
            return Scaffold(
              appBar: AppBar(actions: [signOutButton()]),
              body: MessagePanel(error.toString()),
            );
          }
          if (!r.hasData || !p.hasData || !o.hasData) {
            return const Scaffold(body: LoadingCards());
          }
          if (!p.requireData.exists) {
            return Scaffold(
              appBar: AppBar(
                title: const Text('Player profile'),
                actions: [signOutButton()],
              ),
              body: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Heading('Finish registration', 'Your birthdate'),
                    FilledButton.icon(
                      onPressed: saving ? null : birthday,
                      icon: const Icon(Icons.calendar_month),
                      label: const Text('Choose birthdate'),
                    ),
                  ],
                ),
              ),
            );
          }
          return ClubHome(
            owner: r.requireData.claims?['owner'] == true || o.requireData.exists,
            uid: widget.user.uid,
          );
        },
      ),
    ),
  );
}

Widget signOutButton() => IconButton(
  tooltip: 'Sign out',
  onPressed: () => FirebaseAuth.instance.signOut(),
  icon: const Icon(Icons.logout),
);
