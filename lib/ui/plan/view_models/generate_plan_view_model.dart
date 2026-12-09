import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tendra/data/repositories/availability_repository.dart';
import 'package:tendra/data/repositories/exam_repository.dart';
import 'package:tendra/data/repositories/firestore_write.dart';
import 'package:tendra/data/repositories/recovery_repository.dart';
import 'package:tendra/data/repositories/session_repository.dart';
import 'package:tendra/data/repositories/topic_repository.dart';
import 'package:tendra/domain/models/exam.dart';
import 'package:tendra/domain/models/recovery_proposal.dart';
import 'package:tendra/domain/models/study_session.dart';
import 'package:tendra/domain/scheduling/plan_generator.dart';
import 'package:tendra/domain/scheduling/study_progress.dart';
import 'package:tendra/utils/clock.dart';

/// Plan scope meaning "every upcoming exam" (PD-001's default).
const allExamsScope = 'all';

/// A plan the engine proposed, ready for the student to review. Nothing is
/// saved until they press "Save this plan".
class PlanProposal {
  const PlanProposal({
    required this.scope,
    required this.result,
    required this.replaced,
    required this.examTitles,
    required this.topicNames,
  });

  /// "all" or one exam id.
  final String scope;
  final PlanResult result;

  /// Upcoming planned sessions this plan would replace (they become
  /// superseded, never deleted: M17).
  final List<StudySession> replaced;

  /// For showing names: exam id → title, topic id → name.
  final Map<String, String> examTitles;
  final Map<String, String> topicNames;
}

/// State of the Generate plan screen: choose the exams, then review.
class GeneratePlanState {
  const GeneratePlanState({
    this.scope = allExamsScope,
    this.proposal,
    this.isWorking = false,
    this.errorMessage,
  });

  final String scope;

  /// Null while choosing; set once a plan has been created for review.
  final PlanProposal? proposal;

  /// True while creating or saving.
  final bool isWorking;
  final String? errorMessage;

  bool get isReviewing => proposal != null;

  GeneratePlanState copyWith({
    String? scope,
    PlanProposal? Function()? proposal,
    bool? isWorking,
    String? Function()? errorMessage,
  }) {
    return GeneratePlanState(
      scope: scope ?? this.scope,
      proposal: proposal == null ? this.proposal : proposal(),
      isWorking: isWorking ?? this.isWorking,
      errorMessage: errorMessage == null ? this.errorMessage : errorMessage(),
    );
  }
}

/// ViewModel for Generate plan (PD-001, M17).
///
/// [createPlan] gathers the exams, topics, study times and existing
/// sessions, runs [PlanGenerator] and keeps the result for review.
/// [savePlan] writes it in one batch.
class GeneratePlanViewModel extends Notifier<GeneratePlanState> {
  @override
  GeneratePlanState build() => const GeneratePlanState();

  void chooseScope(String scope) =>
      state = state.copyWith(scope: scope, errorMessage: () => null);

  /// Back from the review to choosing exams. Nothing was saved.
  void backToChoosing() =>
      state = state.copyWith(proposal: () => null, errorMessage: () => null);

  Future<void> createPlan() async {
    if (state.isWorking) return;
    state = state.copyWith(isWorking: true, errorMessage: () => null);
    try {
      final proposal = await _propose(state.scope);
      if (!ref.mounted) return;
      state = state.copyWith(isWorking: false, proposal: () => proposal);
    } on DataException catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(isWorking: false, errorMessage: () => e.message);
    } catch (_) {
      if (!ref.mounted) return;
      state = state.copyWith(
        isWorking: false,
        errorMessage: () => 'Could not create your plan. Try again.',
      );
    }
  }

  /// Saves the reviewed plan. Returns the outcome, or null when it was not
  /// saved (the reason is then in [GeneratePlanState.errorMessage]).
  Future<WriteOutcome?> savePlan() async {
    final proposal = state.proposal;
    if (proposal == null || state.isWorking) return null;
    state = state.copyWith(isWorking: true, errorMessage: () => null);
    try {
      final outcome = await ref
          .read(sessionRepositoryProvider)
          .savePlan(
            scope: proposal.scope,
            sessions: proposal.result.sessions,
            replacedSessionIds: [for (final s in proposal.replaced) s.id],
            // O-3: a new plan replaces any recovery still waiting for review.
            pendingRecoveryIds: [
              for (final r
                  in ref.read(recoveryProposalsProvider).value ??
                      const <RecoveryProposal>[])
                if (r.status == RecoveryStatus.pending) r.id,
            ],
          );
      if (ref.mounted) state = state.copyWith(isWorking: false);
      return outcome;
    } on DataException catch (e) {
      if (ref.mounted) {
        state = state.copyWith(isWorking: false, errorMessage: () => e.message);
      }
      return null;
    }
  }

  Future<PlanProposal> _propose(String scope) async {
    final now = ref.read(clockProvider)();
    final exams = await ref.read(examRepositoryProvider).watchExams().first;
    final eligible = [
      for (final exam in exams)
        if (exam.isActive &&
            exam.daysUntil(now) >= 1 &&
            (scope == allExamsScope || exam.id == scope))
          exam,
    ];
    if (eligible.isEmpty) {
      throw const DataException(
        'There is no upcoming exam to plan for. Add an exam first.',
      );
    }

    final availability = ref.read(availabilityRepositoryProvider);
    final weekly = await availability.watchWeekly().first;
    if (!weekly.hasAnyTime) {
      throw const DataException(
        'Set your study times first, so Tendra knows when you can study.',
      );
    }
    final exceptions = await availability.watchExceptions().first;
    final sessions = await ref
        .read(sessionRepositoryProvider)
        .watchSessions()
        .first;

    // Minutes already studied count against each estimate (M3).
    final credited = StudyProgress.creditedByTopic(sessions);

    final topicNames = <String, String>{};
    final planExams = <PlanExam>[];
    final examsWithoutTopics = <Exam>[];
    for (final exam in eligible) {
      final topics = await ref
          .read(topicRepositoryProvider)
          .watchTopics(exam.id)
          .first;
      final open = [
        for (final topic in topics)
          if (!topic.completionConfirmed) topic,
      ];
      if (open.isEmpty) {
        examsWithoutTopics.add(exam);
        continue;
      }
      for (final topic in open) {
        topicNames[topic.id] = topic.name;
      }
      planExams.add(
        PlanExam(
          examId: exam.id,
          title: exam.title,
          examDate: exam.examDate,
          topics: [
            for (final topic in open)
              PlanTopic(
                topicId: topic.id,
                name: topic.name,
                // Only what is still to study is planned (M3): the
                // estimate minus focused minutes already credited.
                remainingMinutes: StudyProgress.remainingMinutes(
                  topic.estimatedMinutes,
                  credited[topic.id] ?? 0,
                ),
              ),
          ],
        ),
      );
    }
    if (planExams.isEmpty) {
      final names = examsWithoutTopics.map((e) => e.title).join(', ');
      throw DataException('Add topics to $names first.');
    }

    // Upcoming planned sessions of the exams being planned are replaced.
    // Everything else keeps its time: finished, partial, interrupted and
    // in-progress sessions (M17), and other exams' planned sessions when
    // only one exam is planned (PD-001).
    final planned = {for (final exam in planExams) exam.examId};
    final replaced = <StudySession>[];
    final busy = <BusyTime>[];
    for (final session in sessions) {
      final replaces =
          session.isUpcoming(now) && planned.contains(session.examId);
      if (replaces) {
        replaced.add(session);
      } else if (session.status.isKept || session.isUpcoming(now)) {
        busy.add(BusyTime(session.plannedStart, session.plannedEnd));
      }
    }

    final result = PlanGenerator.generate(
      now: now,
      exams: planExams,
      weekly: weekly,
      exceptions: exceptions,
      busy: busy,
    );

    return PlanProposal(
      scope: scope,
      result: result,
      replaced: replaced,
      examTitles: {for (final exam in eligible) exam.id: exam.title},
      topicNames: topicNames,
    );
  }
}

final generatePlanViewModelProvider =
    NotifierProvider.autoDispose<GeneratePlanViewModel, GeneratePlanState>(
      GeneratePlanViewModel.new,
    );
