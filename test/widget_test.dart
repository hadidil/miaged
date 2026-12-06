import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miaged/login_screen.dart';
import 'package:miaged/theme.dart';

Future<void> mountLogin(
  WidgetTester tester,
  Future<void> Function(String, String) signIn,
) => tester.pumpWidget(
  MaterialApp(
    theme: miagedTheme,
    home: LoginScreen(signIn: signIn),
  ),
);

Future<void> enterCredentials(WidgetTester tester) async {
  await tester.enterText(find.byType(TextFormField).first, 'demo@example.com');
  await tester.enterText(find.byType(TextFormField).last, 'password123');
}

void main() {
  testWidgets('affiche les champs du sujet et masque le mot de passe', (
    tester,
  ) async {
    await mountLogin(tester, (_, _) async {});

    expect(find.text('MIAGED'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Se connecter'), findsOneWidget);
    expect(
      tester.widget<EditableText>(find.byType(EditableText).last).obscureText,
      isTrue,
    );
  });

  testWidgets('valide le formulaire vide sans appeler Firebase', (
    tester,
  ) async {
    var calls = 0;
    await mountLogin(tester, (_, _) async => calls++);

    await tester.tap(find.text('Se connecter'));
    await tester.pumpAndSettle();

    expect(calls, 0);
    expect(find.text('Saisissez votre login.'), findsOneWidget);
    expect(find.text('Saisissez votre mot de passe.'), findsOneWidget);
  });

  testWidgets('un identifiant refusé permet une nouvelle tentative', (
    tester,
  ) async {
    var calls = 0;
    await mountLogin(tester, (email, password) async {
      calls++;
      expect(email, 'demo@example.com');
      expect(password, 'password123');
      if (calls == 1) throw FirebaseAuthException(code: 'invalid-credential');
    });
    await enterCredentials(tester);

    await tester.tap(find.text('Se connecter'));
    await tester.pumpAndSettle();
    expect(find.text('Login ou mot de passe incorrect.'), findsOneWidget);

    await tester.tap(find.text('Se connecter'));
    await tester.pumpAndSettle();
    expect(calls, 2);
    expect(find.text('Login ou mot de passe incorrect.'), findsNothing);
  });

  testWidgets('bloque le double envoi pendant la requête', (tester) async {
    final pending = Completer<void>();
    var calls = 0;
    await mountLogin(tester, (_, _) {
      calls++;
      return pending.future;
    });
    await enterCredentials(tester);

    await tester.tap(find.text('Se connecter'));
    await tester.pump();
    final button = find.byType(ElevatedButton);
    expect(tester.widget<ElevatedButton>(button).onPressed, isNull);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(button);
    expect(calls, 1);

    pending.complete();
    await tester.pumpAndSettle();
    expect(tester.widget<ElevatedButton>(button).onPressed, isNotNull);
  });
}
