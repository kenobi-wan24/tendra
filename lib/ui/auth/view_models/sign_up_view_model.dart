import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tendra/data/repositories/auth_repository.dart';
import 'package:tendra/ui/core/view_models/form_status.dart';

/// ViewModel for the Sign Up screen (Figma S05).
///
/// After the account is created the student is signed in and the router
/// opens Home by itself.
class SignUpViewModel extends Notifier<FormStatus> {
  @override
  FormStatus build() => FormStatus.idle;

  /// Returns true when the account was created.
  Future<bool> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    if (state.isSubmitting) return false;
    state = FormStatus.submitting;
    try {
      await ref
          .read(authRepositoryProvider)
          .signUp(
            fullName: fullName.trim(),
            email: email.trim(),
            password: password,
          );
      if (ref.mounted) state = FormStatus.idle;
      return true;
    } on AuthException catch (e) {
      if (ref.mounted) state = FormStatus(errorMessage: e.message);
      return false;
    }
  }
}

final signUpViewModelProvider =
    NotifierProvider.autoDispose<SignUpViewModel, FormStatus>(
      SignUpViewModel.new,
    );
