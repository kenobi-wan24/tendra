import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:tendra/routing/routes.dart';
import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';
import 'package:tendra/ui/core/themes/tendra_tokens.dart';
import 'package:tendra/ui/core/ui/tendra_button.dart';
import 'package:tendra/ui/home/view_models/home_view_model.dart';

/// "Your next step" (HOME-02): shown until the student has a study plan.
///
/// A mint panel (the "Up next" shape: radius 16, top-left 4) holding Home's
/// one primary button. It recommends a single next step, then lists the
/// three things a plan needs, each with a mark and words: exam, topics and
/// study times.
class HomeNextStepPanel extends StatelessWidget {
  const HomeNextStepPanel({super.key, required this.state});

  final HomeUiState state;

  @override
  Widget build(BuildContext context) {
    final step = _StepCopy.of(state);
    final exam = state.nextExam?.exam;
    final topicCount = state.nextExamTopics.length;

    return Container(
      padding: const EdgeInsets.fromLTRB(
        TendraSpace.s16,
        TendraSpace.s24,
        TendraSpace.s16,
        TendraSpace.s16,
      ),
      decoration: const BoxDecoration(
        color: TendraColors.mint,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(4),
          topRight: Radius.circular(TendraRadius.card),
          bottomLeft: Radius.circular(TendraRadius.card),
          bottomRight: Radius.circular(TendraRadius.card),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('YOUR NEXT STEP', style: TendraText.overline),
          const SizedBox(height: TendraSpace.s8),
          Semantics(
            header: true,
            child: Text(step.title, style: TendraText.section),
          ),
          const SizedBox(height: TendraSpace.s8),
          Text(step.body, style: TendraText.bodyS),
          const SizedBox(height: TendraSpace.s16),
          _ChecklistRow(
            label: 'Exam',
            ready: exam != null,
            detail: exam == null
                ? 'Not added yet.'
                : '${exam.title}, ${DateFormat('EEEE, d MMMM').format(exam.examDate)}.',
          ),
          _ChecklistRow(
            label: 'Study topics',
            ready: topicCount > 0,
            detail: topicCount == 0
                ? 'Not added yet.'
                : '$topicCount ${topicCount == 1 ? 'topic' : 'topics'}, '
                      '${formatStudyTime(state.estimatedMinutes)} to study.',
          ),
          _ChecklistRow(
            label: 'Study times',
            ready: state.hasStudyTimes,
            onTap: () => context.push(Routes.availability),
            detail: state.hasStudyTimes
                ? '${formatStudyTime(state.weeklyStudyMinutes)} a week, '
                      'across ${state.studyDays} '
                      '${state.studyDays == 1 ? 'day' : 'days'}.'
                : 'Not set yet.',
          ),
          if (state.hasPlan)
            _ChecklistRow(
              label: 'Study plan',
              ready: true,
              detail:
                  '${state.upcomingSessions.length} '
                  '${state.upcomingSessions.length == 1 ? 'session' : 'sessions'} '
                  'coming up.',
            ),
          const SizedBox(height: TendraSpace.s16),
          TendraPrimaryButton(
            label: step.button,
            icon: Icons.arrow_forward,
            onPressed: () => step.onPressed(context),
          ),
        ],
      ),
    );
  }
}

/// Words and action for each next step.
class _StepCopy {
  const _StepCopy({
    required this.title,
    required this.body,
    required this.button,
    required this.onPressed,
  });

  final String title;
  final String body;
  final String button;
  final void Function(BuildContext context) onPressed;

  static _StepCopy of(HomeUiState state) {
    final exam = state.nextExam?.exam;
    switch (state.nextStep) {
      case HomeNextStep.addExam:
        return _StepCopy(
          title: 'No exams yet',
          body:
              'Add your first exam and its date. Tendra shapes a study plan '
              'around the time you have before that day.',
          button: 'Add an exam',
          onPressed: (context) => context.push(Routes.newExam),
        );
      case HomeNextStep.addTopics:
        return _StepCopy(
          title: 'Add topics for ${exam!.title}',
          body:
              'List what you need to study and roughly how long each part '
              'takes. Each topic becomes a branch of this exam\'s tree.',
          button: 'Add topics',
          onPressed: (context) => context.push(Routes.examTopics(exam.id)),
        );
      case HomeNextStep.setStudyTimes:
        return _StepCopy(
          title: 'Tell Tendra when you can study',
          body:
              'Your plan will fit inside your weekly study times and never '
              'go past your exam date.',
          button: 'Set study times',
          onPressed: (context) => context.push(Routes.availability),
        );
      case HomeNextStep.generatePlan:
        return _StepCopy(
          title: 'Ready to plan',
          body:
              'Your exam, topics and study times are in place. Tendra can '
              'now shape a plan that fits them.',
          button: 'Generate study plan',
          onPressed: (context) => context.push(Routes.generatePlan),
        );
      case HomeNextStep.planReady:
        final next = state.nextSession!;
        final examTitle = state.examTitles[next.examId] ?? 'your exam';
        final day = DateFormat('EEEE, d MMMM').format(next.plannedStart);
        final time = DateFormat('h:mm a').format(next.plannedStart);
        return _StepCopy(
          title: 'Your plan is ready',
          body: 'Your next session is for $examTitle, on $day at $time.',
          button: 'Create a new plan',
          onPressed: (context) => context.push(Routes.generatePlan),
        );
    }
  }
}

/// One line of the checklist: a mark, the item, and its state in words.
class _ChecklistRow extends StatelessWidget {
  const _ChecklistRow({
    required this.label,
    required this.ready,
    required this.detail,
    this.onTap,
  });

  final String label;
  final bool ready;
  final String detail;

  /// Opens the place to change this item (study times, for now).
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: MergeSemantics(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: TendraSpace.s12),
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: TendraColors.line)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                ready ? Icons.check_circle : Icons.radio_button_unchecked,
                size: 22,
                color: ready ? TendraColors.sage : TendraColors.muted,
              ),
              const SizedBox(width: TendraSpace.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: TendraText.label),
                    const SizedBox(height: 2),
                    Text(detail, style: TendraText.caption),
                  ],
                ),
              ),
              const SizedBox(width: TendraSpace.s8),
              // The state in words, so colour is never the only signal.
              Text(
                ready ? 'Ready' : 'To do',
                style: TendraText.label.copyWith(
                  color: ready ? TendraColors.forest : TendraColors.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
