import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:tendra/routing/routes.dart';
import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';
import 'package:tendra/ui/core/ui/empty_state.dart';
import 'package:tendra/ui/core/ui/load_error.dart';
import 'package:tendra/ui/core/ui/screen_header.dart';
import 'package:tendra/ui/core/ui/tendra_button.dart';
import 'package:tendra/ui/core/ui/tendra_card.dart';
import 'package:tendra/ui/exams/view_models/exams_view_model.dart';
import 'package:tendra/ui/topics/view_models/topics_view_model.dart';

/// Exams list (Figma S12), shown in the Plan tab for now.
///
/// The full "Your plan" hub (S10) will later sit in the Plan tab and open
/// this list from its "Exams" tile.
class ExamsScreen extends ConsumerWidget {
  const ExamsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final exams = ref.watch(examsViewModelProvider);
    void addExam() => context.push(Routes.newExam);

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 120),
        children: [
          ScreenHeader(
            eyebrow: 'Your plan',
            title: 'Exams',
            trailing: CircleIconButton(
              icon: Icons.add,
              tooltip: 'Add exam',
              onPressed: addExam,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Text(
              'Exams anchor your study plan. TENDRA grows sessions backward '
              'from each date.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          ...exams.when(
            loading: () => const [
              Padding(
                padding: EdgeInsets.only(top: 64),
                child: Center(child: CircularProgressIndicator()),
              ),
            ],
            error: (error, _) => [
              LoadError(
                error: error,
                title: 'Exams could not be loaded',
                onRetry: () => ref.invalidate(examsViewModelProvider),
              ),
            ],
            data: (items) => items.isEmpty
                ? [
                    EmptyState(
                      icon: Icons.calendar_today_outlined,
                      title: 'No exams yet',
                      message:
                          'Add your first exam, then break it into topics. '
                          'TENDRA will shape a study plan around the time '
                          'you have.',
                      action: TendraPrimaryButton(
                        label: 'Add an exam',
                        icon: Icons.arrow_forward,
                        onPressed: addExam,
                      ),
                    ),
                  ]
                : [
                    for (final item in items)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                        child: _ExamCard(item: item),
                      ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                      child: _AddAnotherExam(
                        subject: items.first.exam.subject,
                        onAdd: addExam,
                      ),
                    ),
                  ],
          ),
        ],
      ),
    );
  }
}

class _ExamCard extends ConsumerWidget {
  const _ExamCard({required this.item});

  final ExamListItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final exam = item.exam;
    final topicCount = ref
        .watch(topicsViewModelProvider(exam.id))
        .whenOrNull(data: (topics) => topics.length);
    final topicsLabel = topicCount == null
        ? ''
        : ' · $topicCount ${topicCount == 1 ? 'topic' : 'topics'}';

    return TendraCard(
      onTap: () => context.push(Routes.examTopics(exam.id)),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(
              color: TendraColors.mint,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.park_outlined, color: TendraColors.forest),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${exam.subject.toUpperCase()} · ${item.daysLabel}',
                  style: TendraText.eyebrow.copyWith(color: TendraColors.sage),
                ),
                const SizedBox(height: 4),
                Text(
                  exam.title,
                  style: TendraText.title.copyWith(fontSize: 20),
                ),
                const SizedBox(height: 4),
                Text(
                  '${DateFormat('MMM d, y').format(exam.examDate)}$topicsLabel',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: TendraColors.muted),
        ],
      ),
    );
  }
}

/// "Add another exam" prompt under the list (Figma S12).
class _AddAnotherExam extends StatelessWidget {
  const _AddAnotherExam({required this.subject, required this.onAdd});

  final String subject;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: TendraColors.mintSoft,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: TendraColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Add another exam',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(
            'We\'ll balance it with your $subject plan.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 14),
          TendraSecondaryButton(label: 'Add exam', onPressed: onAdd),
        ],
      ),
    );
  }
}
