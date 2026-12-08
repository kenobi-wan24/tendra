import 'package:flutter_test/flutter_test.dart';
import 'package:tendra/data/repositories/auth_repository.dart';

/// The wording shown for each Firebase sign-in problem, and the name saved
/// for a Google account.
void main() {
  group('authExceptionFor', () {
    test('never says whether the email or the password was wrong', () {
      // All three codes give the same sentence, so a stranger cannot use
      // the message to find out which emails have accounts.
      const message =
          'The email or password is incorrect. Check both, or reset your '
          'password.';
      expect(authExceptionFor('user-not-found').message, message);
      expect(authExceptionFor('wrong-password').message, message);
      expect(authExceptionFor('invalid-credential').message, message);
    });

    test('marks "email already in use" so the screen can offer Sign in', () {
      final problem = authExceptionFor('email-already-in-use');
      expect(
        problem.message,
        'An account already uses this email. Sign in instead.',
      );
      expect(problem.emailAlreadyInUse, isTrue);
    });

    test('other problems do not offer the Sign in link', () {
      expect(authExceptionFor('weak-password').emailAlreadyInUse, isFalse);
      expect(authExceptionFor('invalid-credential').emailAlreadyInUse, isFalse);
    });

    test('explains no connection and too many attempts', () {
      expect(
        authExceptionFor('network-request-failed').message,
        'No connection. Check your internet and try again.',
      );
      expect(
        authExceptionFor('too-many-requests').message,
        'Too many attempts. Wait a few minutes, or reset your password.',
      );
    });

    test('an unknown code still gives a usable message', () {
      expect(
        authExceptionFor('some-new-code').message,
        'Something went wrong. Try again.',
      );
    });
  });

  group('profileNameFor', () {
    test('uses the Google name, trimmed', () {
      expect(
        profileNameFor(displayName: '  Maya Chen ', email: 'maya@example.com'),
        'Maya Chen',
      );
    });

    test('falls back to the part of the email before the @', () {
      expect(
        profileNameFor(displayName: null, email: 'maya@example.com'),
        'maya',
      );
      expect(
        profileNameFor(displayName: '   ', email: 'maya@example.com'),
        'maya',
      );
    });

    test('falls back to "Student" when there is no name or email', () {
      expect(profileNameFor(displayName: null, email: ''), 'Student');
    });

    test('is cut to the 80 characters the security rules allow', () {
      final name = profileNameFor(displayName: 'a' * 120, email: '');
      expect(name.length, 80);
    });
  });
}
