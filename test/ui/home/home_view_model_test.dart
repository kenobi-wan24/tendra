import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tendra/data/repositories/auth_repository.dart';
import 'package:tendra/data/repositories/availability_repository.dart';
import 'package:tendra/data/repositories/exam_repository.dart';
import 'package:tendra/data/repositories/session_repository.dart';
import 'package:tendra/data/repositories/topic_repository.dart';
import 'package:tendra/domain/models/availability.dart';
import 'package:tendra/domain/models/topic.dart';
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
        topicRepositoryProvider.overrideWithValue(FakeTopicRepository()),
        availabilityRepositoryProvider.overrideWithValue(
          FakeAvailabilityRepository(),
        ),
        sessionRepositoryProvider.overrideWithValue(FakeSessionRepository()),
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

  group('next step and preparation', () {
    final friday = DateTime(2026, 12, 4, 9);

    /// Reads Home after the fake streams have delivered their first values.
    Future<HomeUiState> settledState({
      List<Topic> topics = const [],
      bool withExam = true,
      WeeklyAvailability? weekly,
    }) async {
      final container = ProviderContainer(
        overrides: [
          clockProvider.overrideWithValue(() => friday),
          authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
          examRepositoryProvider.overrideWithValue(
            FakeExamRepository(withExam ? [biologyExam] : []),
          ),
          topicRepositoryProvider.overrideWithValue(
            FakeTopicRepository(topics),
          ),
          availabilityRepositoryProvider.overrideWithValue(
            FakeAvailabilityRepository(weekly: weekly),
          ),
          sessionRepositoryProvider.overrideWithValue(FakeSessionRepository()),
        ],
      );
      addTearDown(container.dispose);
      // Keep the auto-dispose providers alive while the streams deliver.
      final sub = container.listen(homeViewModelProvider, (_, _) {});
      addTearDown(sub.close);
      for (var i = 0; i < 5; i++) {
        await Future<void>.delayed(Duration.zero);
      }
      return container.read(homeViewModelProvider);
    }

    Topic topic(String id, int minutes) => Topic(
      id: id,
      examId: biologyExam.id,
      name: id,
      estimatedMinutes: minutes,
    );

    test('with no exam, the next step is adding one', () async {
      final state = await settledState(withExam: false);
      expect(state.nextExam, isNull);
      expect(state.nextStep, HomeNextStep.addExam);
    });

    test(
      'with an exam but no topics, the next step is adding topics',
      () async {
        final state = await settledState();
        expect(state.nextExam?.exam.id, biologyExam.id);
        expect(state.nextStep, HomeNextStep.addTopics);
        expect(state.preparedPercent, isNull); // nothing estimated yet
      },
    );

    test('with topics, the next step is setting study times', () async {
      final state = await settledState(
        topics: [topic('cells', 90), topic('genetics', 180)],
      );
      expect(state.nextStep, HomeNextStep.setStudyTimes);
      expect(state.estimatedMinutes, 270);
      // No sessions exist yet, so nothing is studied and no leaf is grown.
      expect(state.preparedPercent, 0);
      expect(state.leaves, 0);
    });

    test('with topics and study times, the next step is the plan', () async {
      final state = await settledState(
        topics: [topic('cells', 90)],
        weekly: WeeklyAvailability({
          DateTime.monday: [const TimeWindow.hm(16, 0, 18, 0)],
        }),
      );
      expect(state.hasStudyTimes, isTrue);
      expect(state.weeklyStudyMinutes, 120);
      expect(state.nextStep, HomeNextStep.generatePlan);
    });

    test('the week runs Monday to Sunday around today', () async {
      final state = await settledState(withExam: false);
      expect(state.week.first, DateTime(2026, 11, 30)); // Monday
      expect(state.week.last, DateTime(2026, 12, 6)); // Sunday
      expect(state.week, contains(DateTime(2026, 12, 4)));
    });
  });

  test('study time reads as minutes and hours', () {
    expect(formatStudyTime(45), '45 min');
    expect(formatStudyTime(120), '2 h');
    expect(formatStudyTime(270), '4 h 30 min');
  });
}
