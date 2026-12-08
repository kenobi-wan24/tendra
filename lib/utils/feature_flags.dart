import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Switches for features that need setup outside the code before they work.
abstract final class FeatureFlags {
  /// "Continue with Google" on Sign in and Sign up.
  ///
  /// On since 8 Dec 2026: the Google provider is enabled in Firebase, the
  /// debug SHA-1 is registered and `android/app/google-services.json` has
  /// the Android OAuth client (`client_type: 1`). A release build, or a
  /// build from another computer, needs its own SHA-1 added in Firebase
  /// first. Set this back to false to hide the button.
  static const googleSignIn = true;
}

/// Read by the sign-in screens. Tests override it to show the button.
final googleSignInEnabledProvider = Provider<bool>(
  (ref) => FeatureFlags.googleSignIn,
);
