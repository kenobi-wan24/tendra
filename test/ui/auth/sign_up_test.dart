import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tendra/data/repositories/auth_repository.dart';

import '../../fakes/fake_repositories.dart';
import '../../helpers/pump_app.dart';

/// Sign up (AUTH-08) and its validation state (AUTH-09).
void main() {
  Future<FakeAuthRepository> openSignUp(
    WidgetTester tester, {
    bool googleSignIn = false,
  }) async {
    final auth = FakeAuthRepository();
    await pumpTendraApp(tester, auth: auth, googleSignIn: googleSignIn);
    await tapVisible(tester, find.text('Create account'));
    await tapVisible(tester, find.text('Skip'));
    expect(find.text('Create your account'), findsOneWidget);
    return auth;
  }

  Future<void> fillForm(WidgetTester tester) async {
    await tester.enterText(find.byType(TextFormField).at(0), 'Maya Chen');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'maya@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(2), 'secret123');
  }

  testWidgets('shows the password rule before anything is typed', (
    tester,
  ) async {
    await openSignUp(tester);

    expect(find.text('At least 6 characters.'), findsOneWidget);
    expect(find.text('Enter your name.'), findsNothing);
  });

  testWidgets('field errors appear on submit, then update while typing', (
    tester,
  ) async {
    await openSignUp(tester);

    await tapVisible(tester, find.text('Create account'));
    expect(find.text('Enter your name.'), findsOneWidget);
    expect(find.text('Enter your email address.'), findsOneWidget);
    expect(find.text('Enter a password.'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(2), 'abc');
    await tester.pumpAndSettle();
    expect(find.text('Use at least 6 characters.'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(2), 'abcdef');
    await tester.pumpAndSettle();
    expect(find.text('Use at least 6 characters.'), findsNothing);
  });

  testWidgets('a valid form creates the account and opens Home', (
    tester,
  ) async {
    await openSignUp(tester);

    await fillForm(tester);
    await tapVisible(tester, find.text('Create account'));

    expect(find.text('Good morning, Maya.'), findsOneWidget);
  });

  testWidgets('an email already in use offers a way to Sign in', (
    tester,
  ) async {
    final auth = await openSignUp(tester);
    auth.nextError = authExceptionFor('email-already-in-use');

    await fillForm(tester);
    await tapVisible(tester, find.text('Create account'));

    expect(
      find.text('An account already uses this email. Sign in instead.'),
      findsOneWidget,
    );
    expect(fieldText(tester, 0), 'Maya Chen'); // nothing was wiped

    // The link inside the message opens Sign in.
    await tapVisible(tester, find.widgetWithText(TextButton, 'Sign in'));
    expect(find.text('Welcome back'), findsOneWidget);
  });

  testWidgets('other failures show the message without a link', (tester) async {
    final auth = await openSignUp(tester);
    auth.nextError = authExceptionFor('network-request-failed');

    await fillForm(tester);
    await tapVisible(tester, find.text('Create account'));

    expect(
      find.text('No connection. Check your internet and try again.'),
      findsOneWidget,
    );
    expect(find.widgetWithText(TextButton, 'Sign in'), findsNothing);
  });

  testWidgets('the footer link opens Sign in', (tester) async {
    await openSignUp(tester);

    await tapVisible(tester, find.text('Already have an account? Sign in'));
    expect(find.text('Welcome back'), findsOneWidget);
  });

  testWidgets('Continue with Google creates the account when switched on', (
    tester,
  ) async {
    await openSignUp(tester, googleSignIn: true);

    await tapVisible(tester, find.text('Continue with Google'));
    expect(find.text('Good morning, Maya.'), findsOneWidget);
  });
}
