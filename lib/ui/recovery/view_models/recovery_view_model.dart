import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tendra/data/repositories/availability_repository.dart';
import 'package:tendra/data/repositories/firestore_write.dart';
import 'package:tendra/data/repositories/recovery_repository.dart';
import 'package:tendra/data/repositories/session_repository.dart';
import 'package:tendra/domain/models/availability.dart';
import 'package:tendra/domain/models/recovery_proposal.dart';
import 'package:tendra/domain/models/study_session.dart';
import 'package:tendra/domain/scheduling/recovery_planner.dart';
import 'package:tendra/ui/exams/view_models/exams_view_model.dart';
import 'package:tendra/ui/topics/view_models/topics_view_model.dart';
import 'package:tendra/utils/clock.dart';

/// Everything recovery needs, joined and ready (DEC-001 M19, M24).
class RecoveryData {
  const RecoveryData({
    required this.now,
    required this.sessions,
    required this.exams,
    required this.weekly,
    required this.exceptions,
    required this.proposals,
    required this.topicNames,
  });

  final DateTime now;

  /// Every session that still counts (superseded ones left out).
  final List<StudySession> sessions;
  final List<RecoveryExam> exams;
  final WeeklyAvailability weekly;
  final List<AvailabilityException> exceptions;

  /// Newest first.
  final List<RecoveryProposal> proposals;
  final Map<String, String> topicNames;

  Map<String, DateTime> get examDates => {
    for (final exam in exams) exam.examId: exam.examDate,
  };

  StudySession? sessionById(String id) {
    for (final s in sessions) {
      if (s.id == id) return s;
    }
    return null;
  }

  String topicName(String id) => topicNames[id] ?? 'Topic';

  String examTitle(String id) {
    for (final exam in exams) {
      if (exam.examId == id) return exam.title;
    }
    return 'Exam';
  }

  /// The latest pending proposal, if any ("Not now" keeps it here).
  RecoveryProposal? get pending {
    for (final p in proposals) {
      if (p.status == RecoveryStatus.pending) return p;
    }
    return null;
  }

  /// Work waiting for new times, after recovery history (M24): sessions of
  /// a rejected proposal are left out, and minutes already moved by an
  /// accepted proposal never move twice.
  List<RecoveryWork> waitingWork() {
    final unfinished = {
      for (final s in sessions) s.id: RecoveryPlanner.unfinishedMinutesOf(s),
    };
    final handled = RecoveryHistory.handled(proposals, unfinished);
    return RecoveryPlanner.workFrom(
      sessions: sessions,
      examDates: examDates,
      now: now,
      excludedSessionIds: handled.excluded,
      movedMinutes: handled.moved,
    );
  }

  /// A fresh proposal for [work].
  RecoveryPlan propose(List<RecoveryWork> work) => RecoveryPlanner.propose(
    now: now,
    work: work,
    exams: exams,
    weekly: weekly,
    exceptions: exceptions,
    sessions: sessions,
  );
}

/// The joined recovery data, or null while anything is still loading.
final recoveryDataProvider = Provider.autoDispose<RecoveryData?>((ref) {
  final now = ref.watch(clockProvider)();
  final sessions = ref.watch(sessionsProvider).value;
  final exams = ref.watch(examsViewModelProvider).value;
  final weekly = ref.watch(weeklyAvailabilityProvider).value;
  final exceptions = ref.watch(availabilityExceptionsProvider).value;
  final proposals = ref.watch(recoveryProposalsProvider).value;
  if (sessions == null ||
      exams == null ||
      weekly == null ||
      exceptions == null ||
      proposals == null) {
    return null;
  }
  final active = [
    for (final s in sessions)
      if (s.status != SessionStatus.superseded) s,
  ];
  final topicNames = <String, String>{};
  for (final examId in {for (final s in active) s.examId}) {
    for (final topic in ref.watch(topicsViewModelProvider(examId)).value ??
        const []) {
      topicNames[topic.id] = topic.name;
    }
  }
  return RecoveryData(
    now: now,
    sessions: active,
    exams: [
      for (final item in exams)
        RecoveryExam(
          examId: item.exam.id,
          title: item.exam.title,
          examDate: item.exam.examDate,
        ),
    ],
    weekly: weekly,
    exceptions: exceptions,
    proposals: proposals,
    topicNames: topicNames,
  );
});

/// What Home shows for recovery (Figma A3).
sealed class RecoveryReminder {
  const RecoveryReminder();
}

/// Nothing waiting: no entry on Home.
class NoRecovery extends RecoveryReminder {
  const NoRecovery();
}

/// A stored pending proposal: "New times are ready".
class PendingRecovery extends RecoveryReminder {
  const PendingRecovery(this.proposal);
  final RecoveryProposal proposal;
}

/// Before the first review: worked out on the phone, nothing stored (M24).
class WaitingRecovery extends RecoveryReminder {
  const WaitingRecovery({required this.sessions, required this.minutes});
  final int sessions;
  final int minutes;
}

final recoveryReminderProvider = Provider.autoDispose<RecoveryReminder>((ref) {
  final data = ref.watch(recoveryDataProvider);
  if (data == null) return const NoRecovery();
  final pending = data.pending;
  if (pending != null) return PendingRecovery(pending);
  final work = data.waitingWork();
  if (work.isEmpty) return const NoRecovery();
  return WaitingRecovery(
    sessions: work.expand((w) => w.sourceSessionIds).toSet().length,
    minutes: work.fold(0, (sum, w) => sum + w.unfinishedMinutes),
  );
});

/// The review screen's state (Figma A1, A2, A4, A6).
class RecoveryReviewState {
  const RecoveryReviewState({
    this.proposalId,
    this.isOpening = false,
    this.nothingToMove = false,
    this.isWorking = false,
    this.errorMessage,
    this.changedStarts = const {},
    this.editingIndex,
    this.updatedTimes = const [],
  });

  /// The proposal on screen. Null until it is opened or stored.
  final String? proposalId;
  final bool isOpening;

  /// Nothing waits for new times.
  final bool nothingToMove;
  final bool isWorking;
  final String? errorMessage;

  /// Times the student chose with "Change", by item index. Saved only on
  /// Accept.
  final Map<int, DateTime> changedStarts;

  /// The item whose "Change" panel is open.
  final int? editingIndex;

  /// The old times that were no longer valid at Accept (for the notice).
  final List<DateTime> updatedTimes;

  RecoveryReviewState copyWith({
    String? Function()? proposalId,
    bool? isOpening,
    bool? nothingToMove,
    bool? isWorking,
    String? Function()? errorMessage,
    Map<int, DateTime>? changedStarts,
    int? Function()? editingIndex,
    List<DateTime>? updatedTimes,
  }) => RecoveryReviewState(
    proposalId: proposalId != null ? proposalId() : this.proposalId,
    isOpening: isOpening ?? this.isOpening,
    nothingToMove: nothingToMove ?? this.nothingToMove,
    isWorking: isWorking ?? this.isWorking,
    errorMessage: errorMessage != null ? errorMessage() : this.errorMessage,
    changedStarts: changedStarts ?? this.changedStarts,
    editingIndex: editingIndex != null ? editingIndex() : this.editingIndex,
    updatedTimes: updatedTimes ?? this.updatedTimes,
  );
}

/// ViewModel for the recovery review (MVP steps 10–11, M24).
///
/// - Opening it shows the pending proposal, or stores a new one the first
///   time (nothing is stored before that).
/// - "Change" keeps the new time on the phone until Accept.
/// - Accept checks every time again. If one is no longer valid, the old
///   proposal is superseded and a fresh one is shown with the reason;
///   invalid times are never applied.
/// - "Not now" changes nothing. Reject happens only after the dialog.
class RecoveryReviewViewModel extends Notifier<RecoveryReviewState> {
  @override
  RecoveryReviewState build() => const RecoveryReviewState();

  RecoveryRepository get _repo => ref.read(recoveryRepositoryProvider);

  /// Called once the data has loaded.
  Future<void> open(RecoveryData data) async {
    if (state.proposalId != null || state.isOpening || state.nothingToMove) {
      return;
    }
    final pending = data.pending;
    if (pending != null) {
      state = state.copyWith(proposalId: () => pending.id);
      return;
    }
    final work = data.waitingWork();
    if (work.isEmpty) {
      state = state.copyWith(nothingToMove: true);
      return;
    }
    state = state.copyWith(isOpening: true, errorMessage: () => null);
    try {
      final saved = await _repo.createProposal(
        plan: data.propose(work),
        sourceSessionIds: [
          for (final w in work) ...w.sourceSessionIds,
        ],
      );
      if (!ref.mounted) return;
      state = state.copyWith(isOpening: false, proposalId: () => saved.id);
    } on DataException catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(isOpening: false, errorMessage: () => e.message);
    }
  }

  /// The items as they will be saved: the proposal's, with any changed
  /// times applied.
  List<ProposalItem> itemsOf(RecoveryProposal proposal) => [
    for (final (i, entry) in proposal.items.indexed)
      state.changedStarts[i] == null
          ? entry
          : ProposalItem(
              item: entry.item.movedTo(state.changedStarts[i]!),
              changed: true,
            ),
  ];

  void startEditing(int index) =>
      state = state.copyWith(editingIndex: () => index);

  void cancelEditing() => state = state.copyWith(editingIndex: () => null);

  /// "Use 4:15 PM": keeps the new time until Accept.
  void chooseTime(int index, DateTime start) => state = state.copyWith(
    changedStarts: {...state.changedStarts, index: start},
    editingIndex: () => null,
  );

  /// Accept, after checking every time again (M24).
  Future<void> accept(RecoveryData data, RecoveryProposal proposal) async {
    if (state.isWorking) return;
    state = state.copyWith(isWorking: true, errorMessage: () => null);
    try {
      final items = itemsOf(proposal);
      final invalid = RecoveryPlanner.invalidItems(
        now: data.now,
        items: [for (final i in items) i.item],
        examDates: data.examDates,
        weekly: data.weekly,
        exceptions: data.exceptions,
        sessions: data.sessions,
      );
      if (invalid.isEmpty) {
        await _repo.accept(proposal.id, items);
        if (ref.mounted) state = state.copyWith(isWorking: false);
        return;
      }
      // A time is no longer valid: never apply it. Replace the proposal
      // with a fresh one and ask again.
      final work = data.waitingWork();
      final saved = await _repo.createProposal(
        plan: data.propose(work),
        sourceSessionIds: [for (final w in work) ...w.sourceSessionIds],
        replaces: proposal.id,
        changeReason: RecoveryProposal.reasonTimesChanged,
      );
      if (!ref.mounted) return;
      state = RecoveryReviewState(
        proposalId: saved.id,
        updatedTimes: [for (final i in invalid) items[i].item.start],
      );
    } on DataException catch (e) {
      if (ref.mounted) {
        state = state.copyWith(isWorking: false, errorMessage: () => e.message);
      }
    }
  }

  /// "Keep current plan" in the dialog. Returns true when saved.
  Future<bool> reject(String proposalId) async {
    if (state.isWorking) return false;
    state = state.copyWith(isWorking: true, errorMessage: () => null);
    try {
      await _repo.reject(proposalId);
      if (ref.mounted) state = state.copyWith(isWorking: false);
      return true;
    } on DataException catch (e) {
      if (ref.mounted) {
        state = state.copyWith(isWorking: false, errorMessage: () => e.message);
      }
      return false;
    }
  }
}

final recoveryReviewViewModelProvider =
    NotifierProvider.autoDispose<RecoveryReviewViewModel, RecoveryReviewState>(
      RecoveryReviewViewModel.new,
    );
