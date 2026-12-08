import 'package:firebase_auth/firebase_auth.dart';

/// Thin wrapper around Firebase Authentication. No app logic lives here.
///
/// `FirebaseAuth.instance` is only touched when a method is called, so
/// creating this class in a test (without Firebase) is safe.
class AuthService {
  AuthService({FirebaseAuth? auth}) : _authOverride = auth;

  final FirebaseAuth? _authOverride;

  FirebaseAuth get _auth => _authOverride ?? FirebaseAuth.instance;

  /// Emits when the student signs in or out, and when their profile
  /// (for example the display name) changes.
  Stream<User?> userChanges() => _auth.userChanges();

  User? get currentUser => _auth.currentUser;

  Future<User> createAccount({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    return credential.user!;
  }

  Future<void> updateDisplayName(User user, String displayName) =>
      user.updateDisplayName(displayName);

  Future<void> signIn({required String email, required String password}) =>
      _auth.signInWithEmailAndPassword(email: email, password: password);

  /// Signs in with the ID token Google returned for the chosen account.
  /// Firebase creates the account the first time.
  Future<User> signInWithGoogleIdToken(String idToken) async {
    final credential = await _auth.signInWithCredential(
      GoogleAuthProvider.credential(idToken: idToken),
    );
    return credential.user!;
  }

  /// Asks Firebase to email a password-reset link to [email].
  Future<void> sendPasswordResetEmail(String email) =>
      _auth.sendPasswordResetEmail(email: email);

  Future<void> signOut() => _auth.signOut();
}
