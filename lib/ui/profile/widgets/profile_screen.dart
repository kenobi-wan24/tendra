import 'package:flutter/material.dart';

import 'package:tendra/ui/core/ui/empty_state.dart';
import 'package:tendra/ui/core/ui/screen_header.dart';

/// Profile tab (Figma: "Profile").
///
/// Foundation version: header and placeholder. Account details, appearance,
/// study character, availability, settings, and sign-out are added on
/// Days 2 and 12.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: ListView(
        children: const [
          ScreenHeader(eyebrow: 'Your space', title: 'Profile'),
          EmptyState(
            icon: Icons.person_outline,
            title: 'Your profile lives here',
            message:
                'Account details, appearance, and your study character will '
                'appear here once sign-in is connected.',
          ),
        ],
      ),
    );
  }
}
