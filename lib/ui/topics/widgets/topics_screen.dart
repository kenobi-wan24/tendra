import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tendra/domain/models/topic.dart';
import 'package:tendra/routing/routes.dart';
import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';
import 'package:tendra/ui/core/ui/empty_state.dart';
import 'package:tendra/ui/core/ui/form_widgets.dart';
import 'package:tendra/ui/core/ui/load_error.dart';
import 'package:tendra/ui/core/ui/screen_header.dart';
import 'package:tendra/ui/core/ui/tendra_button.dart';
import 'package:tendra/ui/core/ui/tendra_card.dart';
import 'package:tendra/ui/exams/view_models/exams_view_model.dart';
import 'package:tendra/ui/topics/view_models/topics_view_model.dart';
import 'package:tendra/ui/topics/widgets/delete_topic_dialog.dart';

/// Topic list for one exam (Figma S15) — the READ and DELETE parts of the
/// Study Topic CRUD feature. CREATE and UPDATE open the topic form (S16).
class TopicsScreen extends ConsumerWidget {
  const TopicsScreen({super.key, required this.examId});

  final String examId;

  Future<void> _delete(BuildContext context, WidgetRef ref, Topic topic) async {
    final confirmed = await confirmDeleteTopic(context, topic);
    if (!confirmed) return;
    final result = await ref
        .read(topicsViewModelProvider(examId).notifier)
        .deleteTopic(topic);
    if (context.mounted) showTendraSnackBar(context, result.message);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final exam = ref.watch(examByIdProvider(examId)).value;
    final topics = ref.watch(topicsViewModelProvider(examId));
    void addTopic() => context.push(Routes.newTopic(examId));

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            ScreenHeader(
              eyebrow: exam?.title ?? 'Exam',
              title: exam == null ? 'Topics' : '${exam.subject} topics',
              onBack: () =>
                  context.canPop() ? context.pop() : context.go(Routes.exams),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              // Figma says "size and confidence shape how many sessions are
              // planned"; confidence is information only (owner decision),
              // so the text mentions estimated time instead.
              child: Text(
                'Topics become branches. Their estimated study time shapes '
                'how many sessions are planned.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
            ...topics.when(
              loading: () => const [
                Padding(
                  padding: EdgeInsets.only(top: 64),
                  child: Center(child: CircularProgressIndicator()),
                ),
              ],
              error: (error, _) => [
                LoadError(
                  error: error,
                  title: 'Topics could not be loaded',
                  onRetry: () =>
                      ref.invalidate(topicsViewModelProvider(examId)),
                ),
              ],
              data: (list) => list.isEmpty
                  ? [
                      EmptyState(
                        icon: Icons.spa_outlined,
                        title: 'No topics yet',
                        message:
                            'Break this exam into topics and estimate the '
                            'time each one needs.',
                        action: TendraPrimaryButton(
                          label: 'Add topic',
                          icon: Icons.add,
                          onPressed: addTopic,
                        ),
                      ),
                    ]
                  : [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                        child: Text(
                          '${list.length} ${list.length == 1 ? 'TOPIC' : 'TOPICS'}'
                          ' · ${_totalMinutes(list)} MIN ESTIMATED',
                          style: TendraText.eyebrow,
                        ),
                      ),
                      for (final topic in list)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                          child: _TopicRow(
                            topic: topic,
                            onEdit: () => context.push(
                              Routes.editTopic(examId, topic.id),
                            ),
                            onDelete: () => _delete(context, ref, topic),
                          ),
                        ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                        child: TendraPrimaryButton(
                          label: 'Add topic',
                          icon: Icons.add,
                          onPressed: addTopic,
                        ),
                      ),
                    ],
            ),
          ],
        ),
      ),
    );
  }

  static int _totalMinutes(List<Topic> topics) =>
      topics.fold(0, (sum, topic) => sum + topic.estimatedMinutes);
}

/// "High confidence", or "Not rated" when the student has not rated the
/// topic (confidence is optional, DEC-001 M12).
String _confidenceText(TopicConfidence? confidence) =>
    confidence == null ? 'Not rated' : '${confidence.label} confidence';

class _TopicRow extends StatelessWidget {
  const _TopicRow({
    required this.topic,
    required this.onEdit,
    required this.onDelete,
  });

  final Topic topic;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return TendraCard(
      onTap: onEdit,
      padding: const EdgeInsets.fromLTRB(16, 14, 4, 14),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: topic.completionConfirmed
                  ? TendraColors.sage
                  : TendraColors.mint,
              shape: BoxShape.circle,
            ),
            child: Icon(
              topic.completionConfirmed ? Icons.check : Icons.spa_outlined,
              size: 20,
              color: topic.completionConfirmed
                  ? TendraColors.surface
                  : TendraColors.forest,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  topic.name,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 3),
                Text(
                  '${_confidenceText(topic.confidence)} · '
                  '${topic.estimatedMinutes} min',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                if (topic.note.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    topic.note,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
                const SizedBox(height: 8),
                _StatusTag(complete: topic.completionConfirmed),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Edit ${topic.name}',
            onPressed: onEdit,
            icon: const Icon(Icons.edit_outlined, size: 20),
            color: TendraColors.forest,
          ),
          IconButton(
            tooltip: 'Delete ${topic.name}',
            onPressed: onDelete,
            icon: const Icon(Icons.delete_outline, size: 20),
            color: TendraColors.error,
          ),
        ],
      ),
    );
  }
}

/// Small status pill. Until study sessions exist, a topic is either
/// "Complete" (only when the student confirmed it) or "Not planned yet".
class _StatusTag extends StatelessWidget {
  const _StatusTag({required this.complete});

  final bool complete;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: complete ? TendraColors.mint : TendraColors.sunlightSoft,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        complete ? 'Complete' : 'Not planned yet',
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: TendraColors.forest,
        ),
      ),
    );
  }
}
