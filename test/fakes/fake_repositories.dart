import 'dart:async';

import 'package:tendra/data/repositories/auth_repository.dart';
import 'package:tendra/data/repositories/availability_repository.dart';
import 'package:tendra/data/repositories/exam_repository.dart';
import 'package:tendra/data/repositories/firestore_write.dart';
import 'package:tendra/data/repositories/preferences_repository.dart';
import 'package:tendra/data/repositories/recovery_repository.dart';
import 'package:tendra/data/repositories/session_repository.dart';
import 'package:tendra/data/repositories/topic_repository.dart';
import 'package:tendra/domain/models/app_user.dart';
import 'package:tendra/domain/models/availability.dart';
import 'package:tendra/domain/models/exam.dart';
import 'package:tendra/domain/models/recovery_proposal.dart';
import 'package:tendra/domain/models/study_session.dart';
import 'package:tendra/domain/scheduling/plan_generator.dart';
import 'package:tendra/domain/scheduling/recovery_planner.dart';
import 'package:tendra/domain/models/topic.dart';

/// In-memory stand-ins for the Firebase repositories, used ONLY by tests so
/// ViewModels and screens can be tested without a network. The real app
/// always uses Firestore.

const testUser = AppUser(
  uid: 'user-1',
  email: 'maya@example.com',
  displayName: 'Maya Chen',
);

/// An exam 8 days after the tests' fixed "now" (4 Dec 2026).
final biologyExam = Exam(
  id: 'exam-bio',
  title: 'Biology Unit Test',
  subject: 'Biology',
  examDate: DateTime(2026, 12, 12),
);

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({AppUser? user}) : _current = user;

  AppUser? _current;
  final _changes = StreamController<AppUser?>.broadcast();

  /// When set, the next sign-in / sign-up / reset / Google call throws it.
  AuthException? nextError;

  /// When set, every call waits here until the test completes it. Used to
  /// look at a screen while it says "Signing in".
  Completer<void>? hold;

  /// When true, "Continue with Google" behaves as if the student closed
  /// Google's account chooser.
  bool googleChooserClosed = false;

  /// Every address a reset email was "sent" to.
  final passwordResetEmails = <String>[];

  Future<void> _waitThenThrowIfFailing() async {
    await hold?.future;
    final error = nextError;
    nextError = null;
    if (error != null) throw error;
  }

  @override
  Stream<AppUser?> userChanges() async* {
    yield _current;
    yield* _changes.stream;
  }

  @override
  AppUser? get currentUser => _current;

  void _setUser(AppUser? user) {
    _current = user;
    _changes.add(user);
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    await _waitThenThrowIfFailing();
    _setUser(AppUser(uid: 'user-1', email: email));
  }

  @override
  Future<bool> signInWithGoogle() async {
    await _waitThenThrowIfFailing();
    if (googleChooserClosed) return false;
    _setUser(testUser);
    return true;
  }

  @override
  Future<void> sendPasswordReset({required String email}) async {
    await _waitThenThrowIfFailing();
    passwordResetEmails.add(email);
  }

  @override
  Future<void> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    await _waitThenThrowIfFailing();
    _setUser(AppUser(uid: 'user-1', email: email, displayName: fullName));
  }

  @override
  Future<void> signOut() async => _setUser(null);
}

class FakeExamRepository implements ExamRepository {
  FakeExamRepository([List<Exam> exams = const []]) : exams = [...exams];

  final List<Exam> exams;
  final _changes = StreamController<void>.broadcast();
  int _nextId = 1;

  @override
  Stream<List<Exam>> watchExams() async* {
    yield [...exams];
    yield* _changes.stream.map((_) => [...exams]);
  }

  @override
  Stream<Exam?> watchExam(String examId) =>
      watchExams().map((list) => list.where((e) => e.id == examId).firstOrNull);

  @override
  Future<WriteOutcome> createExam(ExamInput input) async {
    final id = 'exam-${_nextId++}';
    exams.add(
      Exam(
        id: id,
        title: input.title,
        subject: input.subject,
        examDate: input.examDate,
        notes: input.notes,
      ),
    );
    _changes.add(null);
    return WriteOutcome(id: id);
  }
}

class FakeTopicRepository implements TopicRepository {
  FakeTopicRepository([List<Topic> topics = const []]) : topics = [...topics];

  final List<Topic> topics;
  final _changes = StreamController<void>.broadcast();
  int _nextId = 1;

  /// When set, the next write throws it (to test error handling).
  DataException? nextError;

  /// When true, writes report "saved on this phone" (offline).
  bool offline = false;

  List<Topic> _forExam(String examId) =>
      topics.where((t) => t.examId == examId).toList();

  void _throwIfFailing() {
    final error = nextError;
    nextError = null;
    if (error != null) throw error;
  }

  @override
  Stream<List<Topic>> watchTopics(String examId) async* {
    yield _forExam(examId);
    yield* _changes.stream.map((_) => _forExam(examId));
  }

  @override
  Future<WriteOutcome> createTopic(String examId, TopicInput input) async {
    _throwIfFailing();
    final id = 'topic-${_nextId++}';
    topics.add(
      Topic(
        id: id,
        examId: examId,
        name: input.name.trim(),
        note: input.note.trim(),
        confidence: input.confidence,
        estimatedMinutes: input.estimatedMinutes,
      ),
    );
    _changes.add(null);
    return WriteOutcome(id: id, queuedOffline: offline);
  }

  @override
  Future<WriteOutcome> updateTopic(
    String examId,
    String topicId,
    TopicInput input,
  ) async {
    _throwIfFailing();
    final index = topics.indexWhere((t) => t.id == topicId);
    if (index < 0) throw const DataException('Could not update this topic.');
    final old = topics[index];
    topics[index] = Topic(
      id: old.id,
      examId: old.examId,
      name: input.name.trim(),
      note: input.note.trim(),
      confidence: input.confidence,
      estimatedMinutes: input.estimatedMinutes,
      completionConfirmed: old.completionConfirmed,
    );
    _changes.add(null);
    return WriteOutcome(id: topicId, queuedOffline: offline);
  }

  @override
  Future<WriteOutcome> deleteTopic(String examId, String topicId) async {
    _throwIfFailing();
    topics.removeWhere((t) => t.id == topicId);
    _changes.add(null);
    return WriteOutcome(id: topicId, queuedOffline: offline);
  }

  @override
  Future<WriteOutcome> setCompletion(
    String examId,
    String topicId, {
    required bool complete,
  }) async {
    _throwIfFailing();
    final index = topics.indexWhere((t) => t.id == topicId);
    if (index < 0) throw const DataException('Could not update this topic.');
    final old = topics[index];
    topics[index] = Topic(
      id: old.id,
      examId: old.examId,
      name: old.name,
      note: old.note,
      confidence: old.confidence,
      estimatedMinutes: old.estimatedMinutes,
      completionConfirmed: complete,
    );
    _changes.add(null);
    return WriteOutcome(id: topicId, queuedOffline: offline);
  }
}

class FakeAvailabilityRepository implements AvailabilityRepository {
  FakeAvailabilityRepository({
    WeeklyAvailability? weekly,
    List<AvailabilityException> exceptions = const [],
  }) : weekly = weekly ?? WeeklyAvailability.empty,
       exceptions = [...exceptions];

  WeeklyAvailability weekly;
  final List<AvailabilityException> exceptions;
  final _changes = StreamController<void>.broadcast();

  /// How many times [save] ran (to check one batch per save).
  int saves = 0;

  /// When set, the next save throws it (to test error handling).
  DataException? nextError;

  @override
  Stream<WeeklyAvailability> watchWeekly() async* {
    yield weekly;
    yield* _changes.stream.map((_) => weekly);
  }

  @override
  Stream<List<AvailabilityException>> watchExceptions() async* {
    yield _sorted();
    yield* _changes.stream.map((_) => _sorted());
  }

  List<AvailabilityException> _sorted() =>
      [...exceptions]..sort((a, b) => a.date.compareTo(b.date));

  @override
  Future<WriteOutcome> save({
    required WeeklyAvailability weekly,
    required List<AvailabilityException> exceptions,
    required List<String> removedExceptionKeys,
  }) async {
    final error = nextError;
    nextError = null;
    if (error != null) throw error;
    saves++;
    this.weekly = weekly;
    this.exceptions
      ..removeWhere(
        (e) =>
            removedExceptionKeys.contains(e.key) ||
            exceptions.any((n) => n.key == e.key),
      )
      ..addAll(exceptions);
    _changes.add(null);
    return const WriteOutcome(id: 'weekly');
  }
}

class FakeSessionRepository implements SessionRepository {
  FakeSessionRepository([List<StudySession> sessions = const []])
    : sessions = [...sessions];

  final List<StudySession> sessions;
  final _changes = StreamController<void>.broadcast();
  int _nextId = 1;

  /// Each saved plan's scope, in order (to check one batch per save).
  final savedScopes = <String>[];

  /// When set, the next save throws it (to test error handling).
  DataException? nextError;

  /// Starts listening for changes before the first value, like a Firestore
  /// snapshot stream, so a write made right after the first value (the
  /// app-start interruption check) is never lost.
  @override
  Stream<List<StudySession>> watchSessions() async* {
    final changes = StreamController<void>();
    final subscription = _changes.stream.listen(changes.add);
    try {
      yield _sorted();
      yield* changes.stream.map((_) => _sorted());
    } finally {
      unawaited(subscription.cancel());
    }
  }

  List<StudySession> _sorted() =>
      [...sessions]..sort((a, b) => a.plannedStart.compareTo(b.plannedStart));

  /// The pending recovery proposals the last saved plan superseded (O-3).
  List<String> lastPendingRecoveryIds = const [];

  @override
  Future<WriteOutcome> savePlan({
    required String scope,
    required List<PlannedSession> sessions,
    required List<String> replacedSessionIds,
    List<String> pendingRecoveryIds = const [],
  }) async {
    lastPendingRecoveryIds = pendingRecoveryIds;
    final error = nextError;
    nextError = null;
    if (error != null) throw error;
    final planId = 'plan-${savedScopes.length + 1}';
    savedScopes.add(scope);
    for (var i = 0; i < this.sessions.length; i++) {
      final old = this.sessions[i];
      if (replacedSessionIds.contains(old.id)) {
        this.sessions[i] = StudySession(
          id: old.id,
          examId: old.examId,
          topicId: old.topicId,
          plannedStart: old.plannedStart,
          plannedMinutes: old.plannedMinutes,
          status: SessionStatus.superseded,
          planId: old.planId,
          supersededByPlanId: planId,
        );
      }
    }
    for (final s in sessions) {
      this.sessions.add(
        StudySession(
          id: 'session-${_nextId++}',
          examId: s.examId,
          topicId: s.topicId,
          plannedStart: s.start,
          plannedMinutes: s.minutes,
          status: SessionStatus.planned,
          planId: planId,
        ),
      );
    }
    _changes.add(null);
    return WriteOutcome(id: planId);
  }

  StudySession _byId(String id) => sessions.firstWhere((s) => s.id == id);

  void _replace(
    String id, {
    SessionStatus? status,
    DateTime? startedAt,
    DateTime? Function()? pausedAt,
    int? pausedSeconds,
    int? focusedMinutes,
    DateTime? endedAt,
    DateTime? interruptedAt,
    DateTime? confirmedAt,
  }) {
    final index = sessions.indexWhere((s) => s.id == id);
    final o = sessions[index];
    sessions[index] = StudySession(
      id: o.id,
      examId: o.examId,
      topicId: o.topicId,
      plannedStart: o.plannedStart,
      plannedMinutes: o.plannedMinutes,
      status: status ?? o.status,
      planId: o.planId,
      supersededByPlanId: o.supersededByPlanId,
      startedAt: startedAt ?? o.startedAt,
      pausedAt: pausedAt == null ? o.pausedAt : pausedAt(),
      pausedSeconds: pausedSeconds ?? o.pausedSeconds,
      focusedMinutes: focusedMinutes ?? o.focusedMinutes,
      endedAt: endedAt ?? o.endedAt,
      interruptedAt: interruptedAt ?? o.interruptedAt,
      confirmedAt: confirmedAt ?? o.confirmedAt,
    );
    _changes.add(null);
  }

  void _failIfSet() {
    final error = nextError;
    nextError = null;
    if (error != null) throw error;
  }

  @override
  Future<WriteOutcome> startSession(String id, DateTime at) async {
    _failIfSet();
    _replace(
      id,
      status: SessionStatus.inProgress,
      startedAt: at,
      pausedSeconds: 0,
    );
    return WriteOutcome(id: id);
  }

  @override
  Future<WriteOutcome> pauseSession(String id, DateTime at) async {
    _failIfSet();
    _replace(id, pausedAt: () => at);
    return WriteOutcome(id: id);
  }

  @override
  Future<WriteOutcome> resumeSession(String id, int pausedSeconds) async {
    _failIfSet();
    _replace(id, pausedAt: () => null, pausedSeconds: pausedSeconds);
    return WriteOutcome(id: id);
  }

  @override
  Future<WriteOutcome> endSession(
    String id, {
    required SessionStatus status,
    required int focusedMinutes,
    required DateTime at,
  }) async {
    _failIfSet();
    _replace(
      id,
      status: status,
      focusedMinutes: focusedMinutes,
      endedAt: at,
      pausedAt: () => null,
    );
    return WriteOutcome(id: id);
  }

  @override
  Future<WriteOutcome> markInterrupted(String id, DateTime at) async {
    _failIfSet();
    _replace(id, status: SessionStatus.interrupted, interruptedAt: at);
    return WriteOutcome(id: id);
  }

  @override
  Future<WriteOutcome> confirmInterrupted(
    String id, {
    required SessionStatus status,
    required int focusedMinutes,
    required DateTime at,
  }) async {
    _failIfSet();
    _replace(id, status: status, focusedMinutes: focusedMinutes, endedAt: at);
    return WriteOutcome(id: id);
  }

  @override
  Future<WriteOutcome> confirmPassed(
    String id, {
    required SessionStatus status,
    required int focusedMinutes,
    required DateTime at,
  }) async {
    _failIfSet();
    _replace(
      id,
      status: status,
      focusedMinutes: focusedMinutes,
      confirmedAt: at,
    );
    return WriteOutcome(id: id);
  }

  /// The ids the last "Mark all as missed" changed, in one batch.
  List<String>? lastMissedBatch;

  @override
  Future<WriteOutcome> markAllMissed(List<String> ids, DateTime at) async {
    _failIfSet();
    lastMissedBatch = ids;
    for (final id in ids) {
      _replace(
        id,
        status: SessionStatus.missed,
        focusedMinutes: 0,
        confirmedAt: at,
      );
    }
    return WriteOutcome(id: ids.isEmpty ? '' : ids.first);
  }

  /// For checks in tests.
  StudySession byId(String id) => _byId(id);

  /// The sessions an accepted recovery creates (the same batch in
  /// Firestore): planned, linked to the proposal and their sources (O-2).
  void addRecovered(String recoveryId, List<RecoveryItem> items) {
    for (final item in items) {
      sessions.add(
        StudySession(
          id: 'session-${_nextId++}',
          examId: item.examId,
          topicId: item.topicId,
          plannedStart: item.start,
          plannedMinutes: item.plannedMinutes,
          status: SessionStatus.planned,
          recoveryId: recoveryId,
          recoveredFromSessionIds: item.sourceSessionIds,
        ),
      );
    }
    _changes.add(null);
  }
}

class FakePreferencesRepository implements PreferencesRepository {
  FakePreferencesRepository([this.mode = TimerMode.stopAtPlanned]);

  TimerMode mode;
  final _changes = StreamController<void>.broadcast();

  @override
  Stream<TimerMode> watchTimerMode() async* {
    yield mode;
    yield* _changes.stream.map((_) => mode);
  }

  @override
  Future<WriteOutcome> setTimerMode(TimerMode mode) async {
    this.mode = mode;
    _changes.add(null);
    return const WriteOutcome(id: 'preferences');
  }
}

/// In-memory recovery proposals (M24). Accept adds the new sessions to
/// [sessions] when given, as Firestore's single batch would.
class FakeRecoveryRepository implements RecoveryRepository {
  FakeRecoveryRepository({List<RecoveryProposal>? proposals, this.sessions})
    : proposals = [...?proposals];

  final List<RecoveryProposal> proposals;
  final FakeSessionRepository? sessions;
  final _changes = StreamController<void>.broadcast();
  var _nextId = 1;

  /// Set to make the next write fail with this error.
  DataException? nextError;

  void _failIfSet() {
    final error = nextError;
    nextError = null;
    if (error != null) throw error;
  }

  RecoveryProposal byId(String id) => proposals.firstWhere((p) => p.id == id);

  @override
  Stream<List<RecoveryProposal>> watchProposals() async* {
    final changes = StreamController<void>();
    final subscription = _changes.stream.listen(changes.add);
    try {
      yield [...proposals.reversed];
      yield* changes.stream.map((_) => [...proposals.reversed]);
    } finally {
      unawaited(subscription.cancel());
    }
  }

  void _replace(String id, RecoveryProposal Function(RecoveryProposal) f) {
    final i = proposals.indexWhere((p) => p.id == id);
    proposals[i] = f(proposals[i]);
  }

  RecoveryProposal _with(
    RecoveryProposal p, {
    RecoveryStatus? status,
    List<ProposalItem>? items,
  }) => RecoveryProposal(
    id: p.id,
    status: status ?? p.status,
    items: items ?? p.items,
    unfit: p.unfit,
    sourceSessionIds: p.sourceSessionIds,
    createdAt: p.createdAt,
    decidedAt: status == null ? p.decidedAt : DateTime(2026, 12, 4, 9),
    replacesRecoveryId: p.replacesRecoveryId,
    changeReason: p.changeReason,
  );

  @override
  Future<WriteOutcome> createProposal({
    required RecoveryPlan plan,
    required List<String> sourceSessionIds,
    String? replaces,
    String? changeReason,
  }) async {
    _failIfSet();
    final id = 'recovery-${_nextId++}';
    if (replaces != null) {
      _replace(replaces, (p) => _with(p, status: RecoveryStatus.superseded));
    }
    proposals.add(
      RecoveryProposal(
        id: id,
        status: RecoveryStatus.pending,
        items: [for (final item in plan.items) ProposalItem(item: item)],
        unfit: plan.unfit,
        sourceSessionIds: sourceSessionIds,
        createdAt: DateTime(2026, 12, 4, 9),
        replacesRecoveryId: replaces,
        changeReason: changeReason,
      ),
    );
    _changes.add(null);
    return WriteOutcome(id: id);
  }

  @override
  Future<WriteOutcome> accept(
    String recoveryId,
    List<ProposalItem> items,
  ) async {
    _failIfSet();
    final modified = items.any((i) => i.changed);
    _replace(
      recoveryId,
      (p) => _with(
        p,
        status: modified ? RecoveryStatus.modified : RecoveryStatus.accepted,
        items: items,
      ),
    );
    sessions?.addRecovered(recoveryId, [for (final i in items) i.item]);
    _changes.add(null);
    return WriteOutcome(id: recoveryId);
  }

  @override
  Future<WriteOutcome> reject(String recoveryId) async {
    _failIfSet();
    _replace(recoveryId, (p) => _with(p, status: RecoveryStatus.rejected));
    _changes.add(null);
    return WriteOutcome(id: recoveryId);
  }
}
