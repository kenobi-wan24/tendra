import 'package:flutter/material.dart';

/// Temporary helper while the app is being built step by step.
///
/// Buttons for features that don't exist yet call this instead of doing
/// nothing, so it's obvious during testing which parts are still to come.
/// Remove each call once the real feature is connected.
void showNotReadyYet(BuildContext context, String feature) {
  showNotReadyYetWith(ScaffoldMessenger.of(context), feature);
}

/// Same as [showNotReadyYet], for when you already have the messenger
/// (for example, right after closing a bottom sheet).
void showNotReadyYetWith(ScaffoldMessengerState messenger, String feature) {
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(content: Text('$feature is coming in a later build step.')),
    );
}
