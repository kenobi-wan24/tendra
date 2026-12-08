import 'package:tendra/data/repositories/auth_repository.dart';

/// UI state shared by the Sign in and Sign up screens.
class AuthFormState {
  const AuthFormState({
    this.isSubmitting = false,
    this.isGoogleSubmitting = false,
    this.errorMessage,
    this.emailAlreadyInUse = false,
  });

  /// True while the email-and-password request is running.
  final bool isSubmitting;

  /// True while Google's account chooser is open or being checked.
  final bool isGoogleSubmitting;

  /// Message from the last failed attempt, shown above the main button.
  final String? errorMessage;

  /// True when [errorMessage] is "this email already has an account", so
  /// the screen can offer a "Sign in" link.
  final bool emailAlreadyInUse;

  /// True while either request runs. The View disables the fields and
  /// buttons so nothing can be sent twice.
  bool get isBusy => isSubmitting || isGoogleSubmitting;

  static const idle = AuthFormState();
  static const submitting = AuthFormState(isSubmitting: true);
  static const googleSubmitting = AuthFormState(isGoogleSubmitting: true);

  /// The state after a failed attempt.
  factory AuthFormState.failed(AuthException error) => AuthFormState(
    errorMessage: error.message,
    emailAlreadyInUse: error.emailAlreadyInUse,
  );
}
