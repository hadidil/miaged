import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'firebase_options.dart';
import 'login_screen.dart';
import 'shop_screen.dart';
import 'theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MiagedApp());
}

class MiagedApp extends StatefulWidget {
  const MiagedApp({super.key});

  @override
  State<MiagedApp> createState() => _MiagedAppState();
}

class _MiagedAppState extends State<MiagedApp> {
  late Future<FirebaseAuth> _startup = _initialize();

  Future<FirebaseAuth> _initialize() async {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
    final auth = FirebaseAuth.instance;
    await auth.signOut();
    return auth;
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MIAGED',
      debugShowCheckedModeBanner: false,
      theme: miagedTheme,
      locale: const Locale('fr', 'FR'),
      supportedLocales: const [Locale('fr', 'FR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: FutureBuilder<FirebaseAuth>(
        future: _startup,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Scaffold(
              appBar: AppBar(title: const Text('MIAGED')),
              body: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Impossible de démarrer l’application.'),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () => setState(() => _startup = _initialize()),
                      child: const Text('Réessayer'),
                    ),
                  ],
                ),
              ),
            );
          }
          final auth = snapshot.data;
          if (auth == null) {
            return const Scaffold(
              body: Center(
                child: CircularProgressIndicator(semanticsLabel: 'Démarrage'),
              ),
            );
          }
          return _Session(auth: auth);
        },
      ),
    );
  }
}

class _Session extends StatefulWidget {
  const _Session({required this.auth});

  final FirebaseAuth auth;

  @override
  State<_Session> createState() => _SessionState();
}

class _SessionState extends State<_Session> {
  late final Stream<User?> _changes = widget.auth.authStateChanges();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: _changes,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(semanticsLabel: 'Connexion'),
            ),
          );
        }
        final user = snapshot.data;
        if (user != null) {
          return ShopScreen(key: ValueKey(user.uid), user: user);
        }
        return LoginScreen(
          signIn: (email, password) async {
            await widget.auth.signInWithEmailAndPassword(
              email: email,
              password: password,
            );
          },
        );
      },
    );
  }
}
