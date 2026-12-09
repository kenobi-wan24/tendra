import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tendra/domain/models/availability.dart';
import 'package:tendra/domain/models/recovery_proposal.dart';
import 'package:tendra/domain/models/study_session.dart';
import 'package:tendra/domain/models/topic.dart';
import 'package:tendra/domain/scheduling/recovery_planner.dart';
import 'package:tendra/ui/recovery/widgets/recovery_screen.dart';

import '../../fakes/fake_repositories.dart';
import '../../helpers/pump_app.dart';

/// Recovery (MVP steps 10–11, M19, M24): review new times for missed or
/// partly done sessions, then accept, leave for later or keep the plan.
/// "Now" is Friday 4 December 2026, 9:00 AM.
void main() {
  // Thursday 4:00 PM: confirmed missed, 30 minutes unfinished.
  final missed = StudySession(
    id: 'm1',
    examId: biologyExam.id,
    topicId: 'cells',
    plannedStart: DateTime(2026, 12, 3, 16),
    plannedMinutes: 30,
    status: SessionStatus.missed,
    planId: 'plan-1',
  );

  final weekdays = WeeklyAvailability({
    for (var day = DateTime.monday; day <= DateTime.friday; day++)
      day: [const TimeWindow.hm(16, 0, 18, 0)],
  });

  // The review is a lazy list: items below the screen are not built until
  // scrolled to, so scroll the review itself before finding them.
  Finder reviewList() => find
      .descendant(
        of: find.byType(RecoveryScreen),
        matching: find.byType(Scrollable),
      )
      .first;

  Future<void> scrollTo(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(finder, 300, scrollable: reviewList());
    await tester.pumpAndSettle();
  }

  Future<void> tapInReview(WidgetTester tester, Finder finder) async {
    await scrollTo(tester, finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> pumpWith(
    WidgetTester tester,
    FakeSessionRepository sessions,
    FakeRecoveryRepository recoveries,
  ) {
    return pumpTendraApp(
      tester,
      auth: FakeAuthRepository(user: testUser),
      exams: FakeExamRepository([biologyExam]),
      topics: FakeTopicRepository([
        Topic(
          id: 'cells',
          examId: biologyExam.id,
          name: 'Cells',
          estimatedMinutes: 180,
        ),
      ]),
      availability: FakeAvailabilityRepository(weekly: weekdays),
      sessions: sessions,
      recoveries: recoveries,
    );
  }

  testWidgets('Home reminds without storing; opening the review stores one '
      'pending proposal; "Not now" keeps it pending; Accept adds the moved '
      'session', (tester) async {
    final sessions = FakeSessionRepository([missed]);
    final recoveries = FakeRecoveryRepository(sessions: sessions);
    await pumpWith(tester, sessions, recoveries);

    // A3, first state: worked out on the device, nothing stored (M24 #1).
    expect(find.text('1 session needs a new time'), findsOneWidget);
    expect(recoveries.proposals, isEmpty);

    await tapVisible(tester, find.text('Find new times'));
    expect(find.text('Your week, gently rearranged.'), findsOneWidget);
    expect(recoveries.proposals, hasLength(1));
    expect(recoveries.proposals.single.status, RecoveryStatus.pending);
    await scrollTo(tester, find.text('Nothing changes until you accept.'));
    expect(find.text('Nothing changes until you accept.'), findsOneWidget);

    // "Not now" is not a rejection: the proposal stays pending.
    await tapInReview(tester, find.text('Not now, keep my plan'));
    expect(recoveries.proposals.single.status, RecoveryStatus.pending);
    expect(find.text('New times are ready'), findsOneWidget);
    expect(sessions.sessions, hasLength(1));

    // Reopening uses the stored proposal; it does not store another.
    await tapVisible(tester, find.text('Review new times'));
    expect(recoveries.proposals, hasLength(1));

    await tapInReview(tester, find.text('Accept new times'));
    expect(recoveries.proposals.single.status, RecoveryStatus.accepted);
    expect(find.text('Still growing, just a different way.'), findsOneWidget);

    final moved = sessions.sessions.where((s) => s.isRecovered).toList();
    expect(moved, hasLength(1));
    expect(moved.single.recoveredFromSessionIds, ['m1']);
    expect(moved.single.plannedStart.isAfter(testNow), isTrue);
    // The missed session itself is kept (history is never moved).
    expect(sessions.sessions.where((s) => s.id == 'm1'), hasLength(1));

    await tapInReview(tester, find.text('Back to Home'));
    expect(find.text('New times are ready'), findsNothing);
    expect(find.text('1 session needs a new time'), findsNothing);
  });

  testWidgets('"Don\'t move these sessions" asks first; "Go back" changes '
      'nothing; "Keep current plan" rejects and Home stops offering it', (
    tester,
  ) async {
    final sessions = FakeSessionRepository([missed]);
    final recoveries = FakeRecoveryRepository(sessions: sessions);
    await pumpWith(tester, sessions, recoveries);

    await tapVisible(tester, find.text('Find new times'));
    await tapInReview(tester, find.text('Don\'t move these sessions'));
    expect(find.text('Keep your current plan?'), findsOneWidget);

    await tapVisible(tester, find.text('Go back'));
    expect(recoveries.proposals.single.status, RecoveryStatus.pending);

    await tapInReview(tester, find.text('Don\'t move these sessions'));
    await tapVisible(tester, find.text('Keep current plan'));
    expect(recoveries.proposals.single.status, RecoveryStatus.rejected);
    expect(sessions.sessions, hasLength(1));

    // M24 #3: rejected work is not offered again automatically.
    expect(find.text('1 session needs a new time'), findsNothing);
    expect(find.text('New times are ready'), findsNothing);
  });

  testWidgets('Accept rechecks the times: a time that is no longer free '
      'replaces the proposal and says so, and nothing is saved', (
    tester,
  ) async {
    // Friday 4:00 PM is already taken by a planned session.
    final taken = StudySession(
      id: 't1',
      examId: biologyExam.id,
      topicId: 'cells',
      plannedStart: DateTime(2026, 12, 4, 16),
      plannedMinutes: 30,
      status: SessionStatus.planned,
      planId: 'plan-1',
    );
    final stale = RecoveryProposal(
      id: 'old',
      status: RecoveryStatus.pending,
      items: [
        ProposalItem(
          item: RecoveryItem(
            examId: biologyExam.id,
            topicId: 'cells',
            sourceSessionIds: const ['m1'],
            start: DateTime(2026, 12, 4, 16),
            plannedMinutes: 30,
            unfinishedMinutes: 30,
          ),
        ),
      ],
      unfit: const [],
      sourceSessionIds: const ['m1'],
      createdAt: DateTime(2026, 12, 3, 20),
    );
    final sessions = FakeSessionRepository([missed, taken]);
    final recoveries = FakeRecoveryRepository(
      proposals: [stale],
      sessions: sessions,
    );
    await pumpWith(tester, sessions, recoveries);

    await tapVisible(tester, find.text('Review new times'));
    await tapInReview(tester, find.text('Accept new times'));

    expect(recoveries.byId('old').status, RecoveryStatus.superseded);
    final fresh = recoveries.proposals.last;
    expect(fresh.status, RecoveryStatus.pending);
    expect(fresh.replacesRecoveryId, 'old');
    expect(fresh.changeReason, RecoveryProposal.reasonTimesChanged);
    // The notice is at the top; Accept was at the bottom.
    await tester.scrollUntilVisible(
      find.text('One time was updated'),
      -300,
      scrollable: reviewList(),
    );
    expect(find.text('One time was updated'), findsOneWidget);
    expect(sessions.sessions.where((s) => s.isRecovered), isEmpty);
  });
}
