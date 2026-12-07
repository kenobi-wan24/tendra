import 'package:tendra/domain/models/date_key.dart';

/// Whether an exam is part of current planning. Archived exams keep their
/// history (decision PD-008) but are hidden from planning.
enum ExamStatus { active, archived }

/// An exam the student is preparing for.
///
/// Stored at `users/{uid}/exams/{id}`. Pure Dart: Firestore timestamps are
/// converted to [DateTime] by the service before [Exam.fromMap] runs.
class Exam {
  const Exam({
    required this.id,
    required this.title,
    required this.subject,
    required this.examDate,
    this.notes = '',
    this.status = ExamStatus.active,
    this.createdAt,
    this.updatedAt,
  });

  final String id;

  /// Exam name, e.g. "Biology Unit Test".
  final String title;

  /// Subject, e.g. "Biology". Topics take their subject from their exam.
  final String subject;

  /// Calendar day of the exam (time is midnight). No study session may be
  /// scheduled on or after this day.
  final DateTime examDate;
  final String notes;
  final ExamStatus status;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isActive => status == ExamStatus.active;

  /// Whole days from [today] to the exam (0 = the exam is today,
  /// negative = it has passed).
  int daysUntil(DateTime today) {
    final from = DateKey.dateOnly(today);
    // Use UTC dates so a daylight-saving change can't make a day 23 hours.
    final a = DateTime.utc(from.year, from.month, from.day);
    final b = DateTime.utc(examDate.year, examDate.month, examDate.day);
    return b.difference(a).inDays;
  }

  /// Builds an exam from a Firestore document's data.
  factory Exam.fromMap(String id, Map<String, Object?> map) {
    return Exam(
      id: id,
      title: map['title'] as String? ?? '',
      subject: map['subject'] as String? ?? '',
      examDate: DateKey.tryParse(map['examDate'] as String?) ?? DateTime(1970),
      notes: map['notes'] as String? ?? '',
      status: map['status'] == 'archived'
          ? ExamStatus.archived
          : ExamStatus.active,
      createdAt: map['createdAt'] as DateTime?,
      updatedAt: map['updatedAt'] as DateTime?,
    );
  }
}

/// The fields a student types into the exam form.
class ExamInput {
  const ExamInput({
    required this.title,
    required this.subject,
    required this.examDate,
    this.notes = '',
  });

  final String title;
  final String subject;
  final DateTime examDate;
  final String notes;

  /// Fields saved to Firestore. Timestamps and status are added by the
  /// service when the exam is created.
  Map<String, Object> toMap() => {
    'title': title.trim(),
    'subject': subject.trim(),
    'examDate': DateKey.format(examDate),
    'notes': notes.trim(),
  };
}
