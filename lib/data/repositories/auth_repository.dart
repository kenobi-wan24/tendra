import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tendra/data/services/auth_service.dart';
import 'package:tendra/data/services/user_firestore_service.dart';
import 'package:tendra/domain/models/app_user.dart';

/// A sign-in or sign-up problem, with a message that is safe to show the
/// student.
class AuthException implements Exception {
  const AuthException(this.message);
  final String message;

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

  Future<void> signOut();
}

/// Firebase implementation of [AuthRepository].
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository(this._authService, this._userService);

  final AuthService _authService;
  final UserFirestoreService _userService;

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
      throw AuthException(_messageFor(e.code));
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
      throw AuthException(_messageFor(e.code));
    } catch (_) {
      throw const AuthException('Could not sign you in. Try again.');
    }
  }

  @override
  Future<void> signOut() => _authService.signOut();

  /// Turns Firebase error codes into plain-language messages.
  static String _messageFor(String code) {
    switch (code) {
      case 'invalid-email':
        return 'That email address doesn\'t look right.';
      case 'email-already-in-use':
        return 'An account already uses this email. Try signing in instead.';
      case 'weak-password':
        return 'Choose a stronger password (at least 6 characters).';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'The email or password is incorrect.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'too-many-requests':
        return 'Too many attempts. Wait a moment, then try again.';
      case 'network-request-failed':
        return 'No internet connection. Check your connection and try again.';
      case 'operation-not-allowed':
        return 'Email sign-in is not enabled for this project.';
      default:
        return 'Something went wrong. Try again.';
    }
  }
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return FirebaseAuthRepository(AuthService(), UserFirestoreService());
});

/// The signed-in student (null when signed out), kept up to date.
final currentUserProvider = StreamProvider<AppUser?>((ref) {
  return ref.watch(authRepositoryProvider).userChanges();
});
