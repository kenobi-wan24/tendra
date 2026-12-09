import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tendra/data/repositories/availability_repository.dart';
import 'package:tendra/data/repositories/exam_repository.dart';
import 'package:tendra/data/repositories/session_repository.dart';
import 'package:tendra/data/repositories/topic_repository.dart';
import 'package:tendra/routing/routes.dart';
import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';
import 'package:tendra/ui/core/themes/tendra_tokens.dart';
import 'package:tendra/ui/core/ui/tendra_button.dart';
import 'package:tendra/ui/dev/demo_data.dart';
import 'package:tendra/ui/profile/view_models/profile_view_model.dart';
import 'package:tendra/ui/progress/widgets/progress_widgets.dart';
import 'package:tendra/utils/clock.dart';

/// Profile tab: who is signed in, and the way to everything that is not a
/// tab (owner decision, 10 Dec 2026): exams and topics, study times, and
/// the guide to Tendra's words. Then Sign out.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(profileViewModelProvider);
    final name = user?.displayName?.trim();
    final shownName = (name == null || name.isEmpty) ? 'Student' : name;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          TendraSpace.page,
          TendraSpace.s24,
          TendraSpace.page,
          TendraSpace.s32,
        ),
        children: [
          Semantics(
            header: true,
            child: const Text('Profile', style: TendraText.headline),
          ),
          const SizedBox(height: TendraSpace.s24),
          Row(
            children: [
              CircleAvatar(
                radius: 30,
                backgroundColor: TendraColors.mint,
                child: Text(
                  shownName.characters.first.toUpperCase(),
                  style: TendraText.section.copyWith(fontSize: 24),
                ),
              ),
              const SizedBox(width: TendraSpace.s16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(shownName, style: TendraText.section),
                    if ((user?.email ?? '').isNotEmpty)
                      Text(user?.email ?? '', style: TendraText.caption),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: TendraSpace.s32),
          _HubRow(
            icon: Icons.menu_book_outlined,
            label: 'Exams and topics',
            onTap: () => context.push(Routes.exams),
          ),
          _HubRow(
            icon: Icons.schedule_outlined,
            label: 'Study times',
            onTap: () => context.push(Routes.availability),
          ),
          _HubRow(
            icon: Icons.help_outline,
            label: 'How to read your progress',
            onTap: () => showProgressGuide(context),
            last: true,
          ),
          const SizedBox(height: TendraSpace.s32),
          TendraSecondaryButton(
            label: 'Sign out',
            foregroundColor: TendraColors.error,
            onPressed: () =>
                ref.read(profileViewModelProvider.notifier).signOut(),
          ),
          // Debug and profile builds only: fill an empty account for the
          // class demo. Never in a release build.
          if (!kReleaseMode) const _DemoDataButton(),
          // Debug builds only: a way in to the component gallery.
          if (kDebugMode) ...[
            const SizedBox(height: TendraSpace.s12),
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

/// One way out of Profile: an icon, words and a chevron, on hairlines.
class _HubRow extends StatelessWidget {
  const _HubRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.last = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool last;

  @override
  Widget build(BuildContext context) {
    const line = BorderSide(color: TendraColors.line);
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          decoration: BoxDecoration(
            border: Border(top: line, bottom: last ? line : BorderSide.none),
          ),
          child: Row(
            children: [
              Icon(icon, size: 22, color: TendraColors.forest),
              const SizedBox(width: TendraSpace.s16),
              Expanded(
                child: Text(
                  label,
                  style: TendraText.label.copyWith(
                    color: TendraColors.forest,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const Icon(Icons.chevron_right, color: TendraColors.muted),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Load demo data": asks first, then fills this (empty) account with the
/// demo week from [DemoDataSeeder].
class _DemoDataButton extends ConsumerStatefulWidget {
  const _DemoDataButton();

  @override
  ConsumerState<_DemoDataButton> createState() => _DemoDataButtonState();
}

class _DemoDataButtonState extends ConsumerState<_DemoDataButton> {
  bool _busy = false;

  Future<void> _load() async {
    final go = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Load demo data?'),
        content: const Text(
          'Adds two exams, five topics, study times and a week of past '
          'sessions to this account. Use it on an empty demo account only.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Load demo data'),
          ),
        ],
      ),
    );
    if (go != true || !mounted) return;
    setState(() => _busy = true);
    String message;
    try {
      await DemoDataSeeder(
        exams: ref.read(examRepositoryProvider),
        topics: ref.read(topicRepositoryProvider),
        availability: ref.read(availabilityRepositoryProvider),
        sessions: ref.read(sessionRepositoryProvider),
        now: ref.read(clockProvider)(),
      ).seed();
      message = 'Demo data loaded. Open Home to start.';
    } on StateError catch (e) {
      message = e.message;
    } on Exception catch (e) {
      message = 'Could not load the demo data. $e';
    }
    if (!mounted) return;
    setState(() => _busy = false);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: TendraSpace.s12),
      child: Center(
        child: _busy
            ? const Padding(
                padding: EdgeInsets.all(TendraSpace.s8),
                child: Text('Loading demo data…', style: TendraText.caption),
              )
            : TendraQuietButton(
                label: 'Load demo data (debug)',
                onPressed: _load,
              ),
      ),
    );
  }
}
