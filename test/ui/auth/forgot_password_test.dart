import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tendra/data/repositories/auth_repository.dart';

import '../../fakes/fake_repositories.dart';
import '../../helpers/pump_app.dart';

/// Forgot password (AUTH-06) and "Check your email" (AUTH-07).
void main() {
  /// Opens Forgot password from Sign in. [typedEmail] is typed on Sign in
  /// first, as a student usually would.
  Future<FakeAuthRepository> openForgotPassword(
    WidgetTester tester, {
    String typedEmail = '',
  }) async {
    final auth = FakeAuthRepository();
    await pumpTendraApp(tester, auth: auth);
    await tapVisible(tester, find.text('I already have an account'));
    if (typedEmail.isNotEmpty) {
      await tester.enterText(find.byType(TextFormField).at(0), typedEmail);
    }
    await tapVisible(tester, find.text('Forgot password?'));
    expect(find.text('Reset your password'), findsOneWidget);
    return auth;
  }

  testWidgets('keeps the email typed on Sign in and sends the link', (
    tester,
  ) async {
    final auth = await openForgotPassword(
      tester,
      typedEmail: 'maya@example.com',
    );
    expect(fieldText(tester, 0), 'maya@example.com');

    await tapVisible(tester, find.text('Send reset link'));

    expect(auth.passwordResetEmails, ['maya@example.com']);
    expect(find.text('Check your email'), findsOneWidget);
    expect(
      find.text(
        'If an account uses maya@example.com, a reset link is on its way. '
        'It can take a few minutes; check your spam folder too.',
      ),
      findsOneWidget,
    );

    await tapVisible(tester, find.text('Back to sign in'));
    expect(find.text('Welcome back'), findsOneWidget);
  });

  testWidgets('an invalid email is caught before anything is sent', (
    tester,
  ) async {
    final auth = await openForgotPassword(tester);

    await tapVisible(tester, find.text('Send reset link'));
    expect(find.text('Enter your email address.'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), 'maya');
    await tapVisible(tester, find.text('Send reset link'));
    expect(
      find.text('Enter a valid email address, like name@example.com.'),
      findsOneWidget,
    );

    expect(auth.passwordResetEmails, isEmpty);
    expect(find.text('Check your email'), findsNothing);
  });

  testWidgets('a failure stays on the form and explains itself', (
    tester,
  ) async {
    final auth = await openForgotPassword(
      tester,
      typedEmail: 'maya@example.com',
    );
    auth.nextError = authExceptionFor('network-request-failed');

    await tapVisible(tester, find.text('Send reset link'));

    expect(
      find.text('No connection. Check your internet and try again.'),
      findsOneWidget,
    );
    expect(find.text('Reset your password'), findsOneWidget);
    expect(auth.passwordResetEmails, isEmpty);
  });

  testWidgets('"Use a different email" returns to an empty form', (
    tester,
  ) async {
    await openForgotPassword(tester, typedEmail: 'maya@example.com');
    await tapVisible(tester, find.text('Send reset link'));
    expect(find.text('Check your email'), findsOneWidget);

    await tapVisible(tester, find.text('Use a different email'));

    expect(find.text('Reset your password'), findsOneWidget);
    expect(fieldText(tester, 0), isEmpty);
  });
}
