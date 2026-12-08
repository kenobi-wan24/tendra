import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tendra/data/repositories/auth_repository.dart';
import 'package:tendra/ui/auth/view_models/auth_form_state.dart';

/// ViewModel for the Sign in screen (Figma AUTH-04, AUTH-05, AUTH-10).
///
/// After a successful sign-in the router notices the new user and opens
/// Home by itself, so this ViewModel does not navigate.
class SignInViewModel extends Notifier<AuthFormState> {
  @override
  AuthFormState build() => AuthFormState.idle;

  /// Returns true when the student is signed in.
  Future<bool> signIn({required String email, required String password}) async {
    if (state.isBusy) return false;
    state = AuthFormState.submitting;
    try {
      await ref
          .read(authRepositoryProvider)
          .signIn(email: email.trim(), password: password);
      if (ref.mounted) state = AuthFormState.idle;
      return true;
    } on AuthException catch (e) {
      if (ref.mounted) state = AuthFormState.failed(e);
      return false;
    }
  }

  /// Returns true when the student is signed in. Closing Google's account
  /// chooser returns false and shows no error.
  Future<bool> signInWithGoogle() async {
    if (state.isBusy) return false;
    state = AuthFormState.googleSubmitting;
    try {
      final signedIn = await ref
          .read(authRepositoryProvider)
          .signInWithGoogle();
      if (ref.mounted) state = AuthFormState.idle;
      return signedIn;
    } on AuthException catch (e) {
      if (ref.mounted) state = AuthFormState.failed(e);
      return false;
    }
  }

  /// Hides the error box. The View calls this when the student edits a
  /// field, because the message is about the previous attempt.
  void clearError() {
    if (state.errorMessage != null) state = AuthFormState.idle;
  }
}

final signInViewModelProvider =
    NotifierProvider.autoDispose<SignInViewModel, AuthFormState>(
      SignInViewModel.new,
    );
