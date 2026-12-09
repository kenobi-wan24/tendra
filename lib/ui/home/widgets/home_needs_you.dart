import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tendra/routing/routes.dart';
import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';
import 'package:tendra/ui/core/themes/tendra_tokens.dart';
import 'package:tendra/ui/core/ui/notebook_card.dart';
import 'package:tendra/ui/core/ui/tendra_status_mark.dart';
import 'package:tendra/ui/plan/view_models/schedule_view_model.dart';
import 'package:tendra/ui/plan/widgets/schedule_widgets.dart';
import 'package:tendra/ui/recovery/view_models/recovery_view_model.dart';
import 'package:tendra/ui/session/widgets/confirm_passed_widgets.dart';

/// Everything on Home that waits on the student, in one box with a row
/// each (redesign, 10 Dec 2026). It replaces the separate "needs you" and
/// recovery panels, which each had their own large button.
///
///   (?)  2 sessions need you                      >
///        Confirm what happened
///   ─────────────────────────────────────────────
///   (→)  1 session needs a new time               >
///        Find new times
///
/// Sessions to confirm come first (M16), then sessions cut off when the
/// app closed (M8, O-1), then recovery. Shows nothing when nothing waits.
class HomeNeedsYou extends ConsumerWidget {
  const HomeNeedsYou({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final schedule = ref.watch(scheduleProvider);
    final passed = schedule.needingConfirmation;
    final interrupted = [
      for (final item in schedule.items)
        if (item.needsInterruptionConfirm) item,
    ];
    final reminder = ref.watch(recoveryReminderProvider);

    final rows = <Widget?>[
      if (passed.isNotEmpty)
        _NeedsRow(
          status: TendraStatus.needsConfirmation,
          title: passed.length == 1
              ? '1 session needs you'
              : '${passed.length} sessions need you',
          action: 'Confirm what happened',
          onTap: () => passed.length == 1
              ? showSessionDetails(context, passed.single)
              : showPassedSessions(context),
        ),
      // One row each: the student says what happened in each session.
      for (final item in interrupted)
        _NeedsRow(
          status: item.status,
          title: item.topicName,
          action: item.statusText,
          onTap: () => showSessionDetails(context, item),
        ),
      switch (reminder) {
        NoRecovery() => null,
        WaitingRecovery(:final sessions) => _NeedsRow(
          status: TendraStatus.moved,
          title: sessions == 1
              ? '1 session needs a new time'
              : '$sessions sessions need new times',
          action: 'Find new times',
          onTap: () => context.push(Routes.recovery),
        ),
        PendingRecovery() => _NeedsRow(
          status: TendraStatus.moved,
          title: 'New times are ready',
          action: 'Review new times',
          onTap: () => context.push(Routes.recovery),
        ),
      },
    ].whereType<Widget>().toList();

    if (rows.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: TendraSpace.s16),
      child: NotebookCard(
        padding: EdgeInsets.zero,
        child: Column(
          children: [
            for (final (i, row) in rows.indexed) ...[
              if (i > 0) const Divider(height: 1, indent: TendraSpace.s16),
              row,
            ],
          ],
        ),
      ),
    );
  }
}

class _NeedsRow extends StatelessWidget {
  const _NeedsRow({
    required this.status,
    required this.title,
    required this.action,
    required this.onTap,
  });

  final TendraStatus status;
  final String title;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '$title. $action.',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: TendraSpace.s16,
              vertical: TendraSpace.s12,
            ),
            child: Row(
              children: [
                TendraStatusMark(status),
                const SizedBox(width: TendraSpace.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: TendraText.titleS),
                      Text(
                        action,
                        style: TendraText.label.copyWith(
                          color: TendraColors.forestLight,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: TendraColors.muted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
