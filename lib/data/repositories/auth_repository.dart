import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'package:tendra/data/services/auth_service.dart';
import 'package:tendra/data/services/google_sign_in_service.dart';
import 'package:tendra/data/services/user_firestore_service.dart';
import 'package:tendra/domain/models/app_user.dart';
import 'package:tendra/domain/validation/validators.dart';

/// A sign-in or sign-up problem, with a message that is safe to show the
/// student. The message says what happened and how to fix it.
class AuthException implements Exception {
  const AuthException(this.message, {this.emailAlreadyInUse = false});

  final String message;

  /// True when sign-up failed because the email already has an account, so
  /// the screen can offer a "Sign in" link next to the message.
  final bool emailAlreadyInUse;

  @override
  String toString() => 'AuthException: $message';
}

/// Single source of truth for "who is signed in".
///
/// ViewModels depend on this abstract class, never on Firebase directly.
/// Tests replace it with an in-memory fake.
abstract class AuthRepository {
  /// The current student, or null when signed out.
  Stream<AppUser?> userChanges();

  AppUser? get currentUser;

  /// Creates an account and signs the student in.
  /// Throws [AuthException] on failure.
  Future<void> signUp({
    required String fullName,
    required String email,
    required String password,
  });

  /// Throws [AuthException] on failure.
  Future<void> signIn({required String email, required String password});

  /// Opens Google's account chooser and signs the student in. The first
  /// time, this also creates their Tendra account.
  ///
  /// Returns false when the student closes the chooser without picking an
  /// account (not an error). Throws [AuthException] on failure.
  Future<bool> signInWithGoogle();

  /// Sends a password-reset email. Throws [AuthException] on failure.
  ///
  /// For privacy it does not reveal whether an account exists for [email]:
  /// "no such account" is treated like success.
  Future<void> sendPasswordReset({required String email});

  Future<void> signOut();
}

/// Firebase implementation of [AuthRepository].
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository(
    this._authService,
    this._userService,
    this._googleService,
  );

  final AuthService _authService;
  final UserFirestoreService _userService;
  final GoogleSignInService _googleService;

  static AppUser? _toAppUser(User? user) => user == null
      ? null
      : AppUser(
          uid: user.uid,
          email: user.email ?? '',
          displayName: user.displayName,
        );

  @override
  Stream<AppUser?> userChanges() => _authService.userChanges().map(_toAppUser);

  @override
  AppUser? get currentUser => _toAppUser(_authService.currentUser);

  @override
  Future<void> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final User user;
    try {
      user = await _authService.createAccount(email: email, password: password);
    } on FirebaseAuthException catch (e) {
      throw authExceptionFor(e.code);
    } catch (_) {
      throw const AuthException('Could not create your account. Try again.');
    }

    // The account now exists and the student is signed in. Saving the name
    // and the users/{uid} profile is best-effort: if it fails, the account
    // still works and the name can be added later from Profile.
    try {
      await _authService.updateDisplayName(user, fullName);
      await _userService.createProfile(
        uid: user.uid,
        fullName: fullName,
        email: email,
      );
    } catch (error) {
      debugPrint('Profile setup after sign-up failed: $error');
    }
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    try {
      await _authService.signIn(email: email, password: password);
    } on FirebaseAuthException catch (e) {
      throw authExceptionFor(e.code);
    } catch (_) {
      throw const AuthException('Could not sign you in. Try again.');
    }
  }

  @override
  Future<bool> signInWithGoogle() async {
    final User user;
    try {
      final idToken = await _googleService.requestIdToken();
      if (idToken == null) return false; // the student closed the chooser
      user = await _authService.signInWithGoogleIdToken(idToken);
    } on FirebaseAuthException catch (e) {
      throw authExceptionFor(e.code);
    } on GoogleSignInException catch (e) {
      debugPrint('Google Sign-In failed: ${e.code} ${e.description}');
      throw const AuthException(
        'Could not sign you in with Google. Try again, or use your email '
        'and password.',
      );
    } catch (_) {
      throw const AuthException(
        'Could not sign you in with Google. Try again.',
      );
    }

    // Signed in. Saving the users/{uid} profile is best-effort, as in
    // sign-up: the account works even if this fails.
    try {
      await _userService.createProfileIfMissing(
        uid: user.uid,
        fullName: profileNameFor(
          displayName: user.displayName,
          email: user.email ?? '',
        ),
        email: user.email ?? '',
      );
    } catch (error) {
      debugPrint('Profile setup after Google Sign-In failed: $error');
    }
    return true;
  }

  @override
  Future<void> sendPasswordReset({required String email}) async {
    try {
      await _authService.sendPasswordResetEmail(email);
    } on FirebaseAuthException catch (e) {
      // Never tell a stranger whether this email has an account.
      if (e.code == 'user-not-found') return;
      throw authExceptionFor(e.code);
    } catch (_) {
      throw const AuthException('Could not send the reset email. Try again.');
    }
  }

  @override
  Future<void> signOut() async {
    final usedGoogle =
        _authService.currentUser?.providerData.any(
          (provider) => provider.providerId == 'google.com',
        ) ??
        false;
    await _authService.signOut();

    // Also forget the Google account, so the chooser appears next time
    // instead of silently reusing the last account.
    if (usedGoogle) {
      try {
        await _googleService.signOut();
      } catch (error) {
        debugPrint('Google sign-out failed: $error');
      }
    }
  }
}

/// Turns a Firebase Authentication error code into a plain-language problem
/// (wording from Figma AUTH-05 and AUTH-09).
AuthException authExceptionFor(String code) {
  switch (code) {
    case 'invalid-email':
      return const AuthException('That email address doesn\'t look right.');
    case 'email-already-in-use':
      return const AuthException(
        'An account already uses this email. Sign in instead.',
        emailAlreadyInUse: true,
      );
    case 'weak-password':
      return const AuthException(
        'Choose a stronger password (at least '
        '${Validators.minPasswordLength} characters).',
      );
    case 'user-not-found':
    case 'wrong-password':
    case 'invalid-credential':
      return const AuthException(
        'The email or password is incorrect. Check both, or reset your '
        'password.',
      );
    case 'user-disabled':
      return const AuthException('This account has been disabled.');
    case 'too-many-requests':
      return const AuthException(
        'Too many attempts. Wait a few minutes, or reset your password.',
      );
    case 'network-request-failed':
      return const AuthException(
        'No connection. Check your internet and try again.',
      );
    case 'account-exists-with-different-credential':
      return const AuthException(
        'This email already has an account. Sign in with your email and '
        'password.',
      );
    case 'operation-not-allowed':
      return const AuthException(
        'This way of signing in is not turned on for Tendra yet.',
      );
    default:
      return const AuthException('Something went wrong. Try again.');
  }
}

/// The name saved in `users/{uid}` for a Google account.
///
/// The security rules need 1 to 80 characters, so a missing Google name
/// falls back to the part of the email before the "@".
String profileNameFor({required String? displayName, required String email}) {
  var name = (displayName ?? '').trim();
  if (name.isEmpty) name = email.split('@').first.trim();
  if (name.isEmpty) name = 'Student';
  if (name.length > Validators.nameMaxLength) {
    name = name.substring(0, Validators.nameMaxLength);
  }
  return name;
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return FirebaseAuthRepository(
    AuthService(),
    UserFirestoreService(),
    GoogleSignInService(),
  );
});

/// The signed-in student (null when signed out), kept up to date.
final currentUserProvider = StreamProvider<AppUser?>((ref) {
  return ref.watch(authRepositoryProvider).userChanges();
});
