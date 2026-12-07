/// The signed-in student, as the rest of the app sees them.
///
/// Pure Dart: it does not depend on Firebase, so ViewModels and tests can use
/// it without a Firebase connection.
class AppUser {
  const AppUser({required this.uid, required this.email, this.displayName});

  /// Firebase Authentication user id. Every Firestore path starts with it:
  /// `users/{uid}/...`.
  final String uid;
  final String email;

  /// Full name entered at sign-up (may be missing for a moment right after
  /// the account is created).
  final String? displayName;

  /// First word of the display name, for greetings like "Good morning, Maya."
  String? get firstName {
    final name = displayName?.trim() ?? '';
    if (name.isEmpty) return null;
    return name.split(RegExp(r'\s+')).first;
  }
}
