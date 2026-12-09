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
    this.startedAt,
    this.pausedAt,
    this.pausedSeconds = 0,
    this.focusedMinutes,
    this.endedAt,
    this.interruptedAt,
    this.confirmedAt,
    this.recoveryId,
    this.recoveredFromSessionIds = const [],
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

  // ---- Focus timer (M8) ----

  /// When the student started the timer.
  final DateTime? startedAt;

  /// Set while the timer is paused.
  final DateTime? pausedAt;

  /// Paused time from earlier pauses, in seconds. Never counted as focus.
  final int pausedSeconds;

  /// Actual focused minutes, kept separate from [plannedMinutes] (M8).
  /// Set when the session is completed or partly done.
  final int? focusedMinutes;

  /// When the session was finished or ended early.
  final DateTime? endedAt;

  /// When the app found the session interrupted. Kept even after the
  /// student confirms the outcome (O-1).
  final DateTime? interruptedAt;

  /// When the student confirmed what happened to a session whose time
  /// passed without the timer (missed, partly done or done; M16).
  final DateTime? confirmedAt;

  /// Set on a session created by an accepted recovery proposal (M24). Its
  /// row shows the label "Moved" (O-2).
  final String? recoveryId;

  /// The missed or partly done sessions whose unfinished work this session
  /// carries (O-2). Empty for an ordinary planned session.
  final List<String> recoveredFromSessionIds;

  /// A session that recovers unfinished work ("Moved", O-2).
  bool get isRecovered => recoveryId != null;

  bool get isPaused => pausedAt != null;

  /// Focused seconds so far: time since the start, minus every pause.
  /// While paused, the clock stands still at the pause.
  int focusedSecondsAt(DateTime now) {
    final start = startedAt;
    if (start == null) return 0;
    final until = pausedAt ?? now;
    final seconds = until.difference(start).inSeconds - pausedSeconds;
    return seconds < 0 ? 0 : seconds;
  }

  /// Minutes that count as study (credited): only completed and partly
  /// done sessions, never planned minutes (M3, M17).
  int get creditedMinutes =>
      status == SessionStatus.completed || status == SessionStatus.partial
      ? (focusedMinutes ?? 0)
      : 0;

  DateTime get plannedEnd =>
      plannedStart.add(Duration(minutes: plannedMinutes));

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
      startedAt: (map['startedAt'] as DateTime?)?.toLocal(),
      pausedAt: (map['pausedAt'] as DateTime?)?.toLocal(),
      pausedSeconds: (map['pausedSeconds'] as num?)?.toInt() ?? 0,
      focusedMinutes: (map['focusedMinutes'] as num?)?.toInt(),
      endedAt: (map['endedAt'] as DateTime?)?.toLocal(),
      interruptedAt: (map['interruptedAt'] as DateTime?)?.toLocal(),
      confirmedAt: (map['confirmedAt'] as DateTime?)?.toLocal(),
      recoveryId: map['recoveryId'] as String?,
      recoveredFromSessionIds: [
        for (final id in map['recoveredFromSessionIds'] as List? ?? const [])
          if (id is String) id,
      ],
    );
  }
}

/// How the focus timer behaves when the planned time is reached. The
/// student chooses (approved 8 Dec 2026). Either way, a session is only
/// completed when they press Finish (M8).
enum TimerMode {
  /// Pause at the planned time and ask: finish, or keep going.
  stopAtPlanned('stop'),

  /// Keep counting past the planned time until they finish.
  keepGoing('continue');

  const TimerMode(this.stored);

  final String stored;

  static TimerMode fromStored(Object? value) =>
      value == keepGoing.stored ? keepGoing : stopAtPlanned;
}
