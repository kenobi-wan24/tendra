import 'package:flutter_test/flutter_test.dart';
import 'package:tendra/domain/models/app_user.dart';
import 'package:tendra/domain/models/date_key.dart';
import 'package:tendra/domain/models/exam.dart';
import 'package:tendra/domain/models/topic.dart';

void main() {
  group('DateKey', () {
    test('formats a date as yyyy-MM-dd', () {
      expect(DateKey.format(DateTime(2026, 12, 7)), '2026-12-07');
      expect(DateKey.format(DateTime(2027, 1, 3, 23, 59)), '2027-01-03');
    });

    test('parses valid text and rejects invalid dates', () {
      expect(DateKey.tryParse('2026-12-07'), DateTime(2026, 12, 7));
      expect(DateKey.tryParse('2026-02-31'), isNull);
      expect(DateKey.tryParse('7/12/2026'), isNull);
      expect(DateKey.tryParse(null), isNull);
    });
  });

  group('Exam', () {
    final exam = Exam(
      id: 'e1',
      title: 'Biology Unit Test',
      subject: 'Biology',
      examDate: DateTime(2026, 12, 12),
    );

    test('counts whole days until the exam, ignoring the time of day', () {
      expect(exam.daysUntil(DateTime(2026, 12, 4, 23, 30)), 8);
      expect(exam.daysUntil(DateTime(2026, 12, 12, 8)), 0);
      expect(exam.daysUntil(DateTime(2026, 12, 13)), -1);
    });

    test('input is saved with the date as yyyy-MM-dd and trimmed text', () {
      final map = ExamInput(
        title: '  Biology Unit Test ',
        subject: 'Biology',
        examDate: DateTime(2026, 12, 12),
      ).toMap();
      expect(map, {
        'title': 'Biology Unit Test',
        'subject': 'Biology',
        'examDate': '2026-12-12',
        'notes': '',
      });
    });

    test('fromMap reads stored fields', () {
      final read = Exam.fromMap('e1', {
        'title': 'Biology Unit Test',
        'subject': 'Biology',
        'examDate': '2026-12-12',
        'status': 'archived',
      });
      expect(read.examDate, DateTime(2026, 12, 12));
      expect(read.isActive, isFalse);
    });
  });

  group('Topic', () {
    test('input toMap stores only the editable fields', () {
      const input = TopicInput(
        name: ' Cell Division ',
        note: 'Mitosis',
        confidence: TopicConfidence.high,
        estimatedMinutes: 150,
      );
      expect(input.toMap(), {
        'name': 'Cell Division',
        'note': 'Mitosis',
        'confidence': 'high',
        'estimatedMinutes': 150,
      });
    });

    test('fromMap reads a stored topic', () {
      final created = DateTime.utc(2026, 12, 4);
      final topic = Topic.fromMap('t1', {
        'examId': 'e1',
        'name': 'Cell Division',
        'note': 'Mitosis',
        'confidence': 'low',
        'estimatedMinutes': 150,
        'completionConfirmed': false,
        'createdAt': created,
      });
      expect(topic.examId, 'e1');
      expect(topic.confidence, TopicConfidence.low);
      expect(topic.estimatedMinutes, 150);
      expect(topic.completionConfirmed, isFalse);
      expect(topic.createdAt, created);
    });

    // Confidence is optional (DEC-001 M12): no rating is ever invented.
    test('missing or unknown confidence means "Not rated" (null)', () {
      expect(TopicConfidence.fromName(null), isNull);
      expect(TopicConfidence.fromName('very high'), isNull);
      expect(TopicConfidence.fromName('high'), TopicConfidence.high);
    });

    test('a topic stored without confidence is read as not rated', () {
      final topic = Topic.fromMap('t1', {
        'examId': 'e1',
        'name': 'Genetics',
        'estimatedMinutes': 90,
      });
      expect(topic.confidence, isNull);
    });

    test('input toMap leaves confidence out when not rated', () {
      const input = TopicInput(name: 'Genetics', estimatedMinutes: 90);
      expect(input.confidence, isNull);
      expect(input.toMap(), {
        'name': 'Genetics',
        'note': '',
        'estimatedMinutes': 90,
      });
      expect(input.toMap().containsKey('confidence'), isFalse);
    });
  });

  test('AppUser first name comes from the display name', () {
    const user = AppUser(uid: 'u', email: 'a@b.co', displayName: 'Maya Chen');
    expect(user.firstName, 'Maya');
    expect(const AppUser(uid: 'u', email: 'a@b.co').firstName, isNull);
  });
}
