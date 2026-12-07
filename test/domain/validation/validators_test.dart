import 'package:flutter_test/flutter_test.dart';
import 'package:tendra/domain/validation/validators.dart';

void main() {
  group('estimatedMinutes', () {
    test('accepts whole minutes from 1 to 6000', () {
      expect(Validators.estimatedMinutes('1'), isNull);
      expect(Validators.estimatedMinutes(' 150 '), isNull);
      expect(Validators.estimatedMinutes('6000'), isNull);
    });

    test('rejects empty, zero, negative, decimals and too large', () {
      expect(Validators.estimatedMinutes(''), isNotNull);
      expect(Validators.estimatedMinutes('0'), isNotNull);
      expect(Validators.estimatedMinutes('-5'), isNotNull);
      expect(Validators.estimatedMinutes('12.5'), isNotNull);
      expect(Validators.estimatedMinutes('6001'), isNotNull);
    });
  });

  group('requiredText', () {
    String? check(String? v) =>
        Validators.requiredText(v, fieldName: 'a topic name', maxLength: 80);

    test('requires non-blank text within the limit', () {
      expect(check('Genetics'), isNull);
      expect(check('   '), 'Enter a topic name.');
      expect(check(null), 'Enter a topic name.');
      expect(check('x' * 81), isNotNull);
      expect(check('x' * 80), isNull);
    });
  });

  test('optionalText allows empty but limits length', () {
    expect(Validators.optionalText('', maxLength: 300), isNull);
    expect(Validators.optionalText('x' * 301, maxLength: 300), isNotNull);
  });

  test('email', () {
    expect(Validators.email('maya@example.com'), isNull);
    expect(Validators.email(''), isNotNull);
    expect(Validators.email('maya@'), isNotNull);
  });

  test('newPassword needs at least 6 characters', () {
    expect(Validators.newPassword('12345'), isNotNull);
    expect(Validators.newPassword('123456'), isNull);
  });

  test('examDate must be today or later', () {
    final today = DateTime(2026, 12, 4, 15);
    expect(Validators.examDate(null, today), isNotNull);
    expect(Validators.examDate(DateTime(2026, 12, 3), today), isNotNull);
    expect(Validators.examDate(DateTime(2026, 12, 4), today), isNull);
    expect(Validators.examDate(DateTime(2026, 12, 12), today), isNull);
  });
}
