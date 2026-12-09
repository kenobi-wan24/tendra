import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tendra/routing/routes.dart';
import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';
import 'package:tendra/ui/core/themes/tendra_tokens.dart';
import 'package:tendra/ui/core/ui/tendra_button.dart';
import 'package:tendra/ui/core/ui/tendra_status_mark.dart';
import 'package:tendra/ui/recovery/view_models/recovery_view_model.dart';

/// Home's way into recovery (Figma A3, DEC-001 M24).
///
/// Two states:
/// - Work is waiting: a reminder worked out on the device. Nothing is
///   stored until the student opens the review.
/// - A proposal is stored and still pending: "New times are ready".
///
/// Shows nothing when there is no unfinished work to move.
class RecoveryHomeEntry extends ConsumerWidget {
  const RecoveryHomeEntry({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reminder = ref.watch(recoveryReminderProvider);
    final (String title, String body, String action) = switch (reminder) {
      NoRecovery() => ('', '', ''),
      WaitingRecovery(:final sessions, :final minutes) => (
        sessions == 1
            ? '1 session needs a new time'
            : '$sessions sessions need new times',
        '$minutes min left to study. See where ${sessions == 1 ? 'it' : 'they'} '
            'can go.',
        'Find new times',
      ),
      PendingRecovery() => (
        'New times are ready',
        'Review them any time. Your plan hasn\'t changed.',
        'Review new times',
      ),
    };
    if (reminder is NoRecovery) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: TendraSpace.s24),
      child: Container(
        padding: const EdgeInsets.all(TendraSpace.s16),
        decoration: BoxDecoration(
          color: TendraColors.surface,
          borderRadius: BorderRadius.circular(TendraRadius.card),
          border: Border.all(color: TendraColors.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const TendraStatusMark(TendraStatus.moved),
                const SizedBox(width: TendraSpace.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: TendraText.titleS),
                      const SizedBox(height: TendraSpace.s4),
                      Text(body, style: TendraText.bodyS),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: TendraSpace.s12),
            TendraSecondaryButton(
              label: action,
              onPressed: () => context.push(Routes.recovery),
            ),
          ],
        ),
      ),
    );
  }
}
