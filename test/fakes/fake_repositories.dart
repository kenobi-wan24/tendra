import 'dart:async';

import 'package:tendra/data/repositories/auth_repository.dart';
import 'package:tendra/data/repositories/availability_repository.dart';
import 'package:tendra/data/repositories/exam_repository.dart';
import 'package:tendra/data/repositories/firestore_write.dart';
import 'package:tendra/data/repositories/session_repository.dart';
import 'package:tendra/data/repositories/topic_repository.dart';
import 'package:tendra/domain/models/app_user.dart';
import 'package:tendra/domain/models/availability.dart';
import 'package:tendra/domain/models/exam.dart';
import 'package:tendra/domain/models/study_session.dart';
import 'package:tendra/domain/scheduling/plan_generator.dart';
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

  @override
  Stream<List<StudySession>> watchSessions() async* {
    yield _sorted();
    yield* _changes.stream.map((_) => _sorted());
  }

  List<StudySession> _sorted() =>
      [...sessions]..sort((a, b) => a.plannedStart.compareTo(b.plannedStart));

  @override
  Future<WriteOutcome> savePlan({
    required String scope,
    required List<PlannedSession> sessions,
    required List<String> replacedSessionIds,
  }) async {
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
}
