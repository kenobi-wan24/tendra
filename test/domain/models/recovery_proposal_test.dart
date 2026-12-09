import 'package:flutter_test/flutter_test.dart';
import 'package:tendra/domain/models/recovery_proposal.dart';
import 'package:tendra/domain/models/study_session.dart';
import 'package:tendra/domain/scheduling/recovery_planner.dart';

/// Stored recovery proposals and what their history means (DEC-001 M24).
void main() {
  RecoveryItem item(List<String> sources, int unfinished, {int planned = 30}) =>
      RecoveryItem(
        examId: 'bio',
        topicId: 'photo',
        sourceSessionIds: sources,
        start: DateTime(2026, 12, 10, 16),
        plannedMinutes: planned,
        unfinishedMinutes: unfinished,
      );

  RecoveryProposal proposal(
    RecoveryStatus status,
    List<RecoveryItem> items, {
    List<String>? sources,
  }) => RecoveryProposal(
    id: 'r-$status',
    status: status,
    items: [for (final i in items) ProposalItem(item: i)],
    unfit: const [],
    sourceSessionIds: sources ?? [for (final i in items) ...i.sourceSessionIds],
  );

  test('a stored item reads back the same', () {
    final original = ProposalItem(item: item(['a', 'b'], 13, planned: 15));
    final read = ProposalItem.tryFromMap(original.toMap())!;
    expect(read.item.sourceSessionIds, ['a', 'b']);
    expect(read.item.start, DateTime(2026, 12, 10, 16));
    expect(read.item.plannedMinutes, 15);
    expect(read.item.unfinishedMinutes, 13);
    expect(read.changed, isFalse);
  });

  test('an unknown status is not guessed', () {
    expect(RecoveryProposal.tryFromMap('x', {'status': 'maybe'}), isNull);
    expect(RecoveryStatus.fromStored('modified'), RecoveryStatus.modified);
  });

  group('history', () {
    final unfinished = {'a': 8, 'b': 5, 'c': 30};

    test('a rejected proposal leaves its sessions out of new proposals', () {
      final h = RecoveryHistory.handled([
        proposal(RecoveryStatus.rejected, [
          item(['c'], 30),
        ]),
      ], unfinished);
      expect(h.excluded, {'c'});
      expect(h.moved, isEmpty);
    });

    test('an accepted proposal counts the minutes it moved, per session, '
        'so they are never moved twice', () {
      final h = RecoveryHistory.handled([
        proposal(RecoveryStatus.accepted, [
          item(['a', 'b'], 13, planned: 15),
        ]),
      ], unfinished);
      expect(h.moved, {'a': 8, 'b': 5});
      expect(h.excluded, isEmpty);
    });

    test('part of a session moved: only the rest can be proposed again', () {
      final h = RecoveryHistory.handled([
        proposal(RecoveryStatus.modified, [
          item(['c'], 20),
        ]),
      ], unfinished);
      expect(h.moved, {'c': 20});
      final session = StudySession(
        id: 'c',
        examId: 'bio',
        topicId: 'photo',
        plannedStart: DateTime(2026, 12, 7, 16),
        plannedMinutes: 30,
        status: SessionStatus.missed,
        focusedMinutes: 0,
      );
      final work = RecoveryPlanner.workFrom(
        sessions: [session],
        examDates: {'bio': DateTime(2026, 12, 12)},
        now: DateTime(2026, 12, 9, 20),
        movedMinutes: h.moved,
      );
      expect(work.single.unfinishedMinutes, 10);
    });

    test('pending and superseded proposals handle nothing', () {
      final h = RecoveryHistory.handled([
        proposal(RecoveryStatus.pending, [
          item(['a'], 8),
        ]),
        proposal(RecoveryStatus.superseded, [
          item(['b'], 5),
        ]),
      ], unfinished);
      expect(h.excluded, isEmpty);
      expect(h.moved, isEmpty);
    });
  });
}
