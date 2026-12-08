/// Form validation rules, kept in one pure-Dart place so they can be unit
/// tested and reused by every form.
///
/// Each method returns an error message to show under the field, or `null`
/// when the value is valid. The same limits are enforced again by the
/// Firestore security rules (firestore.rules), so bad data cannot be saved
/// even if a check here is skipped.
abstract final class Validators {
  // Shared limits. Keep these in step with firestore.rules.
  static const nameMaxLength = 80;
  static const subjectMaxLength = 60;
  static const noteMaxLength = 300;
  static const examNotesMaxLength = 500;
  static const minEstimatedMinutes = 1;
  static const maxEstimatedMinutes = 6000; // 100 hours: catches typos
  static const minPasswordLength = 6; // Firebase Authentication's minimum

  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  /// A required single-line text field with a maximum length.
  static String? requiredText(
    String? value, {
    required String fieldName,
    required int maxLength,
  }) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Enter $fieldName.';
    if (text.length > maxLength) {
      return 'Keep $fieldName under ${maxLength + 1} characters.';
    }
    return null;
  }

  /// An optional text field with a maximum length.
  static String? optionalText(String? value, {required int maxLength}) {
    final text = value?.trim() ?? '';
    if (text.length > maxLength) {
      return 'Keep this under ${maxLength + 1} characters.';
    }
    return null;
  }

  static String? fullName(String? value) =>
      requiredText(value, fieldName: 'your name', maxLength: nameMaxLength);

  static String? email(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Enter your email address.';
    if (!_emailPattern.hasMatch(text)) {
      return 'Enter a valid email address, like name@example.com.';
    }
    return null;
  }

  /// For sign-up: Firebase requires at least 6 characters.
  static String? newPassword(String? value) {
    final text = value ?? '';
    if (text.isEmpty) return 'Enter a password.';
    if (text.length < minPasswordLength) {
      return 'Use at least $minPasswordLength characters.';
    }
    return null;
  }

  /// For sign-in: only check that something was typed.
  static String? password(String? value) =>
      (value ?? '').isEmpty ? 'Enter your password.' : null;

  /// Exam date: required, and not earlier than [today].
  static String? examDate(DateTime? date, DateTime today) {
    if (date == null) return 'Choose the exam date.';
    final day = DateTime(date.year, date.month, date.day);
    final todayDate = DateTime(today.year, today.month, today.day);
    if (day.isBefore(todayDate)) return 'The exam date can\'t be in the past.';
    return null;
  }

  /// Estimated study time: a whole number of minutes, 1 to 6000.
  static String? estimatedMinutes(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Enter the estimated study time.';
    final minutes = int.tryParse(text);
    if (minutes == null) return 'Use whole minutes, for example 150.';
    if (minutes < minEstimatedMinutes) {
      return 'Estimated time must be more than 0 minutes.';
    }
    if (minutes > maxEstimatedMinutes) {
      return 'Keep it at $maxEstimatedMinutes minutes or less. '
          'Split very large topics into smaller ones.';
    }
    return null;
  }
}
