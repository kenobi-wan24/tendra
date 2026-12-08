import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tendra/data/repositories/auth_repository.dart';

import '../../fakes/fake_repositories.dart';
import '../../helpers/pump_app.dart';

/// Sign in (AUTH-04), its error state (AUTH-05) and "Signing in" (AUTH-10).
void main() {
  Future<FakeAuthRepository> openSignIn(
    WidgetTester tester, {
    bool googleSignIn = false,
  }) async {
    final auth = FakeAuthRepository();
    await pumpTendraApp(tester, auth: auth, googleSignIn: googleSignIn);
    await tapVisible(tester, find.text('I already have an account'));
    expect(find.text('Welcome back'), findsOneWidget);
    return auth;
  }

  Future<void> typeEmailAndPassword(WidgetTester tester) async {
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'maya@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'secret123');
  }

  testWidgets('field errors appear on submit, then update while typing', (
    tester,
  ) async {
    await openSignIn(tester);

    // Nothing is shown before the first try.
    expect(find.text('Enter your email address.'), findsNothing);

    await tapVisible(tester, find.text('Sign in'));
    expect(find.text('Enter your email address.'), findsOneWidget);
    expect(find.text('Enter your password.'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), 'maya');
    await tester.pumpAndSettle();
    expect(
      find.text('Enter a valid email address, like name@example.com.'),
      findsOneWidget,
    );

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'maya@example.com',
    );
    await tester.pumpAndSettle();
    expect(
      find.text('Enter a valid email address, like name@example.com.'),
      findsNothing,
    );
  });

  testWidgets('a wrong password explains itself and clears on edit', (
    tester,
  ) async {
    final auth = await openSignIn(tester);
    auth.nextError = authExceptionFor('invalid-credential');

    await typeEmailAndPassword(tester);
    await tapVisible(tester, find.text('Sign in'));

    const message =
        'The email or password is incorrect. Check both, or reset your '
        'password.';
    expect(find.text(message), findsOneWidget);
    expect(find.text('Welcome back'), findsOneWidget); // still on Sign in
    expect(fieldText(tester, 0), 'maya@example.com'); // nothing was wiped

    // The message is about the last try, so editing a field hides it.
    await tester.enterText(find.byType(TextFormField).at(1), 'secret1234');
    await tester.pumpAndSettle();
    expect(find.text(message), findsNothing);
  });

  testWidgets('says "Signing in" and locks the form while it waits', (
    tester,
  ) async {
    final auth = await openSignIn(tester);
    final hold = Completer<void>();
    auth.hold = hold;

    await typeEmailAndPassword(tester);
    await tester.ensureVisible(find.text('Sign in'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign in'));
    await tester.pump(); // the spinner never settles

    expect(find.text('Signing in'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    final email = tester.widget<TextFormField>(
      find.byType(TextFormField).at(0),
    );
    expect(email.enabled, isFalse);

    hold.complete();
    await tester.pumpAndSettle();
    expect(find.text('Good morning.'), findsOneWidget);
  });

  testWidgets('no connection gives a plain message', (tester) async {
    final auth = await openSignIn(tester);
    auth.nextError = authExceptionFor('network-request-failed');

    await typeEmailAndPassword(tester);
    await tapVisible(tester, find.text('Sign in'));

    expect(
      find.text('No connection. Check your internet and try again.'),
      findsOneWidget,
    );
  });

  testWidgets('the footer link opens Sign up', (tester) async {
    await openSignIn(tester);

    await tapVisible(tester, find.text('New to Tendra? Create an account'));
    expect(find.text('Create your account'), findsOneWidget);
  });

  group('Continue with Google', () {
    testWidgets('is hidden until Google Sign-In is switched on', (
      tester,
    ) async {
      await openSignIn(tester);
      expect(find.text('Continue with Google'), findsNothing);
    });

    testWidgets('signs the student in', (tester) async {
      await openSignIn(tester, googleSignIn: true);

      await tapVisible(tester, find.text('Continue with Google'));
      expect(find.text('Good morning, Maya.'), findsOneWidget);
    });

    testWidgets('closing Google\'s chooser is not an error', (tester) async {
      final auth = await openSignIn(tester, googleSignIn: true);
      auth.googleChooserClosed = true;

      await tapVisible(tester, find.text('Continue with Google'));
      expect(find.text('Welcome back'), findsOneWidget);
      expect(find.byIcon(Icons.error_outline), findsNothing);
    });

    testWidgets('a failure explains itself', (tester) async {
      final auth = await openSignIn(tester, googleSignIn: true);
      auth.nextError = const AuthException(
        'Could not sign you in with Google. Try again, or use your email '
        'and password.',
      );

      await tapVisible(tester, find.text('Continue with Google'));
      expect(
        find.text(
          'Could not sign you in with Google. Try again, or use your email '
          'and password.',
        ),
        findsOneWidget,
      );
    });
  });
}
