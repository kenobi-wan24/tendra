/// UI state shared by simple form screens (sign in, sign up, exam and topic
/// forms): is it saving, and did the last attempt fail?
class FormStatus {
  const FormStatus({this.isSubmitting = false, this.errorMessage});

  /// True while the request is running. The View disables the button and
  /// shows a spinner, so the student can't submit twice.
  final bool isSubmitting;

  /// Message from the last failed attempt, shown above the button.
  final String? errorMessage;

  static const idle = FormStatus();
  static const submitting = FormStatus(isSubmitting: true);
}
