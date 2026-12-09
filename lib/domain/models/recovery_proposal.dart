import 'package:tendra/domain/scheduling/recovery_planner.dart';

/// A stored recovery proposal's status (DEC-001 M24).
enum RecoveryStatus {
  /// Waiting for the student. "Not now" keeps it here.
  pending,

  /// Accepted as proposed.
  accepted,

  /// Accepted after the student changed at least one time.
  modified,

  /// "Don't move these sessions", confirmed. Nothing was moved.
  rejected,

  /// Replaced: by a new plan (O-3), or by a fresh proposal when a time was
  /// no longer valid at Accept (M24).
  superseded;

  static RecoveryStatus? fromStored(Object? value) {
    for (final status in values) {
      if (status.name == value) return status;
    }
    return null;
  }

  bool get isDecided => this != pending;
}

/// One proposed session as stored: the engine's item plus whether the
/// student changed its time.
class ProposalItem {
  const ProposalItem({required this.item, this.changed = false});

  final RecoveryItem item;

  /// The student chose another time for it ("Change").
  final bool changed;

  Map<String, Object> toMap() => {
    'examId': item.examId,
    'topicId': item.topicId,
    'sourceSessionIds': item.sourceSessionIds,
    // The service turns this into a Timestamp.
    'start': item.start.toUtc(),
    'plannedMinutes': item.plannedMinutes,
    'unfinishedMinutes': item.unfinishedMinutes,
    'changed': changed,
  };

  static ProposalItem? tryFromMap(Object? value) {
    if (value is! Map) return null;
    final start = value['start'];
    final planned = value['plannedMinutes'];
    final unfinished = value['unfinishedMinutes'];
    if (start is! DateTime || planned is! num || unfinished is! num) {
      return null;
    }
    return ProposalItem(
      item: RecoveryItem(
        examId: value['examId'] as String? ?? '',
        topicId: value['topicId'] as String? ?? '',
        sourceSessionIds: _ids(value['sourceSessionIds']),
        start: start.toLocal(),
        plannedMinutes: planned.toInt(),
        unfinishedMinutes: unfinished.toInt(),
      ),
      changed: value['changed'] == true,
    );
  }
}

/// A stored recovery proposal (`users/{uid}/recoveries/{id}`, M24). Kept
/// forever as recovery history; never deleted.
class RecoveryProposal {
  const RecoveryProposal({
    required this.id,
    required this.status,
    required this.items,
    required this.unfit,
    required this.sourceSessionIds,
    this.createdAt,
    this.decidedAt,
    this.replacesRecoveryId,
    this.changeReason,
  });

  final String id;
  final RecoveryStatus status;
  final List<ProposalItem> items;
  final List<RecoveryUnfit> unfit;

  /// Every unfinished session this proposal covers, placed or waiting.
  final List<String> sourceSessionIds;

  final DateTime? createdAt;
  final DateTime? decidedAt;

  /// Set on a fresh proposal made because an older one went stale (M24).
  final String? replacesRecoveryId;

  /// Why a fresh proposal was made, e.g. "timesChanged". Shown as the
  /// "One time was updated" notice.
  final String? changeReason;

  /// Changed at Accept because a time was no longer valid.
  static const reasonTimesChanged = 'timesChanged';

  RecoveryPlan get plan => RecoveryPlan(
    items: [for (final i in items) i.item],
    unfit: unfit,
  );

  bool get anyChanged => items.any((i) => i.changed);

  static RecoveryProposal? tryFromMap(String id, Map<String, Object?> map) {
    final status = RecoveryStatus.fromStored(map['status']);
    if (status == null) return null;
    return RecoveryProposal(
      id: id,
      status: status,
      items: [
        for (final value in map['items'] as List? ?? const [])
          ?ProposalItem.tryFromMap(value),
      ],
      unfit: [
        for (final value in map['unfit'] as List? ?? const [])
          if (value is Map && value['unfinishedMinutes'] is num)
            RecoveryUnfit(
              examId: value['examId'] as String? ?? '',
              topicId: value['topicId'] as String? ?? '',
              sourceSessionIds: _ids(value['sourceSessionIds']),
              unfinishedMinutes: (value['unfinishedMinutes'] as num).toInt(),
            ),
      ],
      sourceSessionIds: _ids(map['sourceSessionIds']),
      createdAt: (map['createdAt'] as DateTime?)?.toLocal(),
      decidedAt: (map['decidedAt'] as DateTime?)?.toLocal(),
      replacesRecoveryId: map['replacesRecoveryId'] as String?,
      changeReason: map['changeReason'] as String?,
    );
  }

  /// Stored form of the unfit work.
  static Map<String, Object> unfitToMap(RecoveryUnfit unfit) => {
    'examId': unfit.examId,
    'topicId': unfit.topicId,
    'sourceSessionIds': unfit.sourceSessionIds,
    'unfinishedMinutes': unfit.unfinishedMinutes,
  };
}

List<String> _ids(Object? value) => [
  for (final id in value as List? ?? const [])
    if (id is String) id,
];

/// What recovery history means for new proposals (M24).
abstract final class RecoveryHistory {
  /// From the student's stored proposals:
  /// - [excluded]: sessions of a rejected proposal. They are not offered
  ///   again; their minutes stay in each topic's remaining work instead.
  /// - [moved]: unfinished minutes per session that an accepted proposal
  ///   already moved, so they are never moved twice.
  /// Pending and superseded proposals handle nothing.
  static ({Set<String> excluded, Map<String, int> moved}) handled(
    List<RecoveryProposal> proposals,
    Map<String, int> unfinishedBySession,
  ) {
    final excluded = <String>{};
    final moved = <String, int>{};
    for (final proposal in proposals) {
      switch (proposal.status) {
        case RecoveryStatus.rejected:
          excluded.addAll(proposal.sourceSessionIds);
        case RecoveryStatus.accepted || RecoveryStatus.modified:
          for (final entry in proposal.items) {
            // Fill each source session's unfinished minutes in order.
            var left = entry.item.unfinishedMinutes;
            for (final id in entry.item.sourceSessionIds) {
              if (left <= 0) break;
              final room =
                  (unfinishedBySession[id] ?? 0) - (moved[id] ?? 0);
              if (room <= 0) continue;
              final take = room < left ? room : left;
              moved[id] = (moved[id] ?? 0) + take;
              left -= take;
            }
          }
        case RecoveryStatus.pending || RecoveryStatus.superseded:
          break;
      }
    }
    return (excluded: excluded, moved: moved);
  }
}
