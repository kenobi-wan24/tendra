/// How confident the student feels about a topic (Figma S16:
/// "Current confidence: Low / Medium / High").
///
/// INFORMATION ONLY (DEC-001 M12): confidence must never change scheduling
/// or workload calculations.
///
/// OPTIONAL (M12 clarification D1, 6 Dec 2026): a topic may have no rating.
/// "Not rated" is stored by leaving the `confidence` field out, never as a
/// default value such as Medium.
enum TopicConfidence {
  low('Low'),
  medium('Medium'),
  high('High');

  const TopicConfidence(this.label);

  /// Text shown in the app.
  final String label;

  /// Reads the stored value ("low", "medium", "high").
  ///
  /// Returns null ("Not rated") when the value is missing or unknown, so a
  /// rating the student never gave is never invented.
  static TopicConfidence? fromName(String? name) {
    for (final confidence in TopicConfidence.values) {
      if (confidence.name == name) return confidence;
    }
    return null;
  }
}

/// A study topic that belongs to one exam.
///
/// Stored at `users/{uid}/exams/{examId}/topics/{id}`. The subject is not
/// stored here: it comes from the parent exam.
class Topic {
  const Topic({
    required this.id,
    required this.examId,
    required this.name,
    required this.estimatedMinutes,
    this.note = '',
    this.confidence,
    this.completionConfirmed = false,
    this.createdAt,
    this.updatedAt,
  });

  final String id;

  /// Parent exam. A topic is never moved to another exam.
  final String examId;

  /// Topic name, e.g. "Cell Division".
  final String name;

  /// "What needs attention?", e.g. "Mitosis, meiosis, and chromosome
  /// behavior". Optional.
  final String note;

  /// The student's self-rated confidence, or null when not rated.
  final TopicConfidence? confidence;

  /// Estimated study workload in minutes (at least 1).
  final int estimatedMinutes;

  /// True only after the student explicitly marks the topic complete.
  /// Not editable from the topic form.
  final bool completionConfirmed;

  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Builds a topic from a Firestore document's data.
  factory Topic.fromMap(String id, Map<String, Object?> map) {
    return Topic(
      id: id,
      examId: map['examId'] as String? ?? '',
      name: map['name'] as String? ?? '',
      note: map['note'] as String? ?? '',
      confidence: TopicConfidence.fromName(map['confidence'] as String?),
      estimatedMinutes: (map['estimatedMinutes'] as num?)?.toInt() ?? 0,
      completionConfirmed: map['completionConfirmed'] as bool? ?? false,
      createdAt: map['createdAt'] as DateTime?,
      updatedAt: map['updatedAt'] as DateTime?,
    );
  }
}

/// The fields a student can type or change in the topic form (S16).
class TopicInput {
  const TopicInput({
    required this.name,
    required this.estimatedMinutes,
    this.note = '',
    this.confidence,
  });

  final String name;
  final String note;

  /// Null means "Not rated".
  final TopicConfidence? confidence;
  final int estimatedMinutes;

  /// The editable fields saved to Firestore. examId, completionConfirmed and
  /// timestamps are added by the service.
  ///
  /// `confidence` is left out when the topic is not rated.
  Map<String, Object> toMap() => {
    'name': name.trim(),
    'note': note.trim(),
    if (confidence != null) 'confidence': confidence!.name,
    'estimatedMinutes': estimatedMinutes,
  };
}
