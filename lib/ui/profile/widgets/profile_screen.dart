import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tendra/routing/routes.dart';
import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';
import 'package:tendra/ui/core/ui/screen_header.dart';
import 'package:tendra/ui/core/ui/tendra_button.dart';
import 'package:tendra/ui/core/ui/tendra_card.dart';
import 'package:tendra/ui/profile/view_models/profile_view_model.dart';

/// Profile tab (Figma S28), minimal version: the signed-in student and a
/// Sign out button. Statistics, appearance, study character, availability
/// and settings are added later.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(profileViewModelProvider);
    final name = user?.displayName?.trim();

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 120),
        children: [
          const ScreenHeader(eyebrow: 'Your space', title: 'Profile'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: TendraCard(
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: TendraColors.mint,
                    child: Text(
                      (name == null || name.isEmpty) ? '?' : name[0],
                      style: TendraText.title.copyWith(fontSize: 22),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          (name == null || name.isEmpty) ? 'Student' : name,
                          style: TendraText.title.copyWith(fontSize: 20),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          user?.email ?? '',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: TendraSecondaryButton(
              label: 'Sign out',
              foregroundColor: TendraColors.error,
              onPressed: () =>
                  ref.read(profileViewModelProvider.notifier).signOut(),
            ),
          ),
          // Debug builds only: a way in to the component gallery.
          if (kDebugMode) ...[
            const SizedBox(height: 12),
            Center(
              child: TendraQuietButton(
                label: 'Component gallery (debug)',
                onPressed: () => context.push(Routes.componentGallery),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
