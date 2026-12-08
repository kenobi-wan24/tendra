import 'package:google_sign_in/google_sign_in.dart';

/// Thin wrapper around the `google_sign_in` plugin. No app logic lives here.
///
/// The plugin is only touched when a method is called, so creating this
/// class in a test is safe.
class GoogleSignInService {
  bool _initialized = false;

  /// The plugin must be set up once before any other call.
  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    await GoogleSignIn.instance.initialize();
    _initialized = true;
  }

  /// Opens the system account chooser.
  ///
  /// Returns the chosen account's ID token, or null when the student closes
  /// the chooser without picking an account. Throws [GoogleSignInException]
  /// for any other problem.
  Future<String?> requestIdToken() async {
    await _ensureInitialized();
    try {
      final account = await GoogleSignIn.instance.authenticate();
      return account.authentication.idToken;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return null;
      rethrow;
    }
  }

  /// Forgets the Google account on this phone, so the chooser appears again
  /// next time.
  Future<void> signOut() async {
    await _ensureInitialized();
    await GoogleSignIn.instance.signOut();
  }
}
