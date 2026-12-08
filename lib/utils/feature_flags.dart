import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Switches for features that need setup outside the code before they work.
abstract final class FeatureFlags {
  /// "Continue with Google" on Sign in and Sign up.
  ///
  /// Keep this false until the app's SHA-1 fingerprint is registered in the
  /// Firebase console and a fresh `google-services.json` is in
  /// `android/app/`. Until then the button would open and fail, so it is
  /// not shown at all.
  static const googleSignIn = false;
}

/// Read by the sign-in screens. Tests override it to show the button.
final googleSignInEnabledProvider = Provider<bool>(
  (ref) => FeatureFlags.googleSignIn,
);
