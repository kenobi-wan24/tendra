import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:tendra/routing/routes.dart';
import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';
import 'package:tendra/utils/not_ready.dart';

/// Opens the "Quick create" bottom sheet (Figma: "( + )").
///
/// Options: Add an exam, Add study topics, Generate study plan.
/// "Add an exam" opens the exam form. "Add study topics" opens the Plan tab,
/// where the student picks the exam. Plan generation is still a placeholder.
Future<void> showQuickCreateSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => const _QuickCreateSheet(),
  );
}

class _QuickCreateSheet extends StatelessWidget {
  const _QuickCreateSheet();

  @override
  Widget build(BuildContext context) {
    final router = GoRouter.of(context);
    // Close the sheet first, then show the message on the screen behind it.
    void choose(String feature) {
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      showNotReadyYetWith(messenger, feature);
    }

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(
                  radius: 18,
                  backgroundColor: TendraColors.forest,
                  child: Icon(Icons.add, color: TendraColors.surface, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('QUICK CREATE', style: TendraText.eyebrow),
                      const SizedBox(height: 2),
                      Text(
                        'What would you like to add?',
                        style: TendraText.title.copyWith(fontSize: 22),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(),
            _CreateOption(
              icon: Icons.calendar_today_outlined,
              iconBackground: TendraColors.mint,
              title: 'Add an exam',
              subtitle: 'Set a subject, date, and goal',
              onTap: () {
                Navigator.of(context).pop();
                router.push(Routes.newExam);
              },
            ),
            const Divider(),
            _CreateOption(
              icon: Icons.spa_outlined,
              iconBackground: TendraColors.sunlightSoft,
              title: 'Add study topics',
              subtitle: 'Grow branches for what you need to learn',
              onTap: () {
                Navigator.of(context).pop();
                router.go(Routes.plan);
              },
            ),
            const Divider(),
            _CreateOption(
              icon: Icons.autorenew,
              iconBackground: const Color(0xFFEFE0D8),
              title: 'Generate study plan',
              subtitle: 'Build sessions around your exam and time',
              onTap: () => choose('Plan generation'),
            ),
          ],
        ),
      ),
    );
  }
}

class _CreateOption extends StatelessWidget {
  const _CreateOption({
    required this.icon,
    required this.iconBackground,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color iconBackground;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 6),
      onTap: onTap,
      leading: CircleAvatar(
        radius: 22,
        backgroundColor: iconBackground,
        child: Icon(icon, color: TendraColors.forest, size: 20),
      ),
      title: Text(title, style: Theme.of(context).textTheme.titleMedium),
      subtitle: Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
      trailing: const Icon(Icons.arrow_forward, color: TendraColors.forest),
    );
  }
}
