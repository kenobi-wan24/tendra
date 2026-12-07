import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tendra/data/repositories/auth_repository.dart';
import 'package:tendra/data/repositories/exam_repository.dart';
import 'package:tendra/ui/home/view_models/home_view_model.dart';
import 'package:tendra/utils/clock.dart';

import '../../fakes/fake_repositories.dart';

/// ViewModel unit tests: no widgets, just "given this time, expect this state".
void main() {
  HomeUiState stateAt(DateTime time) {
    final container = ProviderContainer(
      overrides: [
        clockProvider.overrideWithValue(() => time),
        authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
        examRepositoryProvider.overrideWithValue(FakeExamRepository()),
      ],
    );
    addTearDown(container.dispose);
    return container.read(homeViewModelProvider);
  }

  test('morning before 12:00', () {
    expect(stateAt(DateTime(2026, 11, 24, 7)).greeting, 'Good morning');
    expect(stateAt(DateTime(2026, 11, 24, 11, 59)).greeting, 'Good morning');
  });

  test('afternoon from 12:00 to 17:59', () {
    expect(stateAt(DateTime(2026, 11, 24, 12)).greeting, 'Good afternoon');
    expect(stateAt(DateTime(2026, 11, 24, 17, 59)).greeting, 'Good afternoon');
  });

  test('evening from 18:00', () {
    expect(stateAt(DateTime(2026, 11, 24, 18)).greeting, 'Good evening');
  });

  test('date label is upper-case weekday, month and day', () {
    expect(
      stateAt(DateTime(2026, 11, 24, 9)).dateLabel,
      'TUESDAY, NOVEMBER 24',
    );
  });
}
