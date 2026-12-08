import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tendra/data/repositories/auth_repository.dart';
import 'package:tendra/ui/auth/view_models/auth_form_state.dart';

/// ViewModel for the Sign up screen (Figma AUTH-08, AUTH-09).
///
/// After the account is created the student is signed in and the router
/// opens Home by itself.
class SignUpViewModel extends Notifier<AuthFormState> {
  @override
  AuthFormState build() => AuthFormState.idle;

  /// Returns true when the account was created.
  Future<bool> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    if (state.isBusy) return false;
    state = AuthFormState.submitting;
    try {
      await ref
          .read(authRepositoryProvider)
          .signUp(
            fullName: fullName.trim(),
            email: email.trim(),
            password: password,
          );
      if (ref.mounted) state = AuthFormState.idle;
      return true;
    } on AuthException catch (e) {
      if (ref.mounted) state = AuthFormState.failed(e);
      return false;
    }
  }

  /// Creates the account with Google (or signs in, if it already exists).
  /// Closing Google's account chooser returns false and shows no error.
  Future<bool> signUpWithGoogle() async {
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

final signUpViewModelProvider =
    NotifierProvider.autoDispose<SignUpViewModel, AuthFormState>(
      SignUpViewModel.new,
    );
