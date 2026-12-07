import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tendra/data/repositories/auth_repository.dart';
import 'package:tendra/ui/core/view_models/form_status.dart';

/// ViewModel for the Sign In screen.
///
/// After a successful sign-in the router notices the new user and opens
/// Home by itself, so this ViewModel does not navigate.
class SignInViewModel extends Notifier<FormStatus> {
  @override
  FormStatus build() => FormStatus.idle;

  /// Returns true when the student is signed in.
  Future<bool> signIn({required String email, required String password}) async {
    if (state.isSubmitting) return false;
    state = FormStatus.submitting;
    try {
      await ref
          .read(authRepositoryProvider)
          .signIn(email: email.trim(), password: password);
      if (ref.mounted) state = FormStatus.idle;
      return true;
    } on AuthException catch (e) {
      if (ref.mounted) state = FormStatus(errorMessage: e.message);
      return false;
    }
  }
}

final signInViewModelProvider =
    NotifierProvider.autoDispose<SignInViewModel, FormStatus>(
      SignInViewModel.new,
    );
