/// The stored status of a study session (DEC-001 M20, category 1).
///
/// "Needs confirmation" and "Moved" are NOT statuses: they are worked out
/// on the device or shown as labels, and never stored.
enum SessionStatus {
  planned,
  inProgress('in_progress'),
  completed,
  partial,
  missed,
  interrupted,
  superseded;

  const SessionStatus([this._stored]);

  final String? _stored;

  /// The value stored in Firestore, e.g. "in_progress".
  String get stored => _stored ?? name;

  /// Reads a stored value. Unknown values return null, so they are never
  /// mistaken for a real status.
  static SessionStatus? fromStored(Object? value) {
    for (final status in values) {
      if (status.stored == value) return status;
    }
    return null;
  }

  /// Sessions a new plan must keep exactly where they are (M17, PD-005):
  /// work that happened or is happening.
  bool get isKept =>
      this == completed ||
      this == partial ||
      this == interrupted ||
      this == inProgress;
}

/// One study session for one topic of one exam.
///
/// Stored at `users/{uid}/sessions/{id}`. A session is never deleted:
/// regeneration and recovery mark replaced sessions `superseded` (M20).
class StudySession {
  const StudySession({
    required this.id,
    required this.examId,
    required this.topicId,
    required this.plannedStart,
    required this.plannedMinutes,
    required this.status,
    this.planId,
    this.supersededByPlanId,
  });

  final String id;

  /// The exam and topic this session belongs to. Never changed (M10).
  final String examId;
  final String topicId;

  /// Planned start, in local time (stored as a UTC timestamp).
  final DateTime plannedStart;

  /// Planned length in minutes (15–90, M18).
  final int plannedMinutes;

  final SessionStatus status;

  /// The plan that created this session.
  final String? planId;

  /// Set when a newer plan replaced this session (M17, G4).
  final String? supersededByPlanId;

  DateTime get plannedEnd => plannedStart.add(Duration(minutes: plannedMinutes));

  /// A planned session whose end has passed without being started: it
  /// needs the student's confirmation (M16). Worked out here, never stored.
  bool needsConfirmation(DateTime now) =>
      status == SessionStatus.planned && !plannedEnd.isAfter(now);

  /// A planned session that has not ended yet.
  bool isUpcoming(DateTime now) =>
      status == SessionStatus.planned && plannedEnd.isAfter(now);

  /// Returns null when the stored data is broken (unknown status, missing
  /// start), so broken sessions are skipped instead of guessed.
  static StudySession? tryFromMap(String id, Map<String, Object?> map) {
    final status = SessionStatus.fromStored(map['status']);
    final start = map['plannedStart'];
    final minutes = map['plannedMinutes'];
    if (status == null || start is! DateTime || minutes is! num) return null;
    return StudySession(
      id: id,
      examId: map['examId'] as String? ?? '',
      topicId: map['topicId'] as String? ?? '',
      plannedStart: start.toLocal(),
      plannedMinutes: minutes.toInt(),
      status: status,
      planId: map['planId'] as String?,
      supersededByPlanId: map['supersededByPlanId'] as String?,
    );
  }
}
