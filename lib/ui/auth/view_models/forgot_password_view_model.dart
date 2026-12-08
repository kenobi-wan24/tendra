import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tendra/data/repositories/auth_repository.dart';
import 'package:tendra/ui/core/view_models/form_status.dart';

/// ViewModel for the Forgot password screen (Figma AUTH-06, AUTH-07).
class ForgotPasswordViewModel extends Notifier<FormStatus> {
  @override
  FormStatus build() => FormStatus.idle;

  /// Returns true when the reset email was sent (or, for privacy, when no
  /// account uses this email: the student sees the same message).
  Future<bool> sendResetLink(String email) async {
    if (state.isSubmitting) return false;
    state = FormStatus.submitting;
    try {
      await ref
          .read(authRepositoryProvider)
          .sendPasswordReset(email: email.trim());
      if (ref.mounted) state = FormStatus.idle;
      return true;
    } on AuthException catch (e) {
      if (ref.mounted) state = FormStatus(errorMessage: e.message);
      return false;
    }
  }

  /// Hides the error box when the student edits the email.
  void clearError() {
    if (state.errorMessage != null) state = FormStatus.idle;
  }
}

final forgotPasswordViewModelProvider =
    NotifierProvider.autoDispose<ForgotPasswordViewModel, FormStatus>(
      ForgotPasswordViewModel.new,
    );
