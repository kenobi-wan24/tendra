import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tendra/ui/core/ui/date_day.dart';
import 'package:tendra/ui/core/ui/exam_countdown.dart';
import 'package:tendra/ui/core/ui/load_segment.dart';
import 'package:tendra/ui/core/ui/pip_niche.dart';
import 'package:tendra/ui/core/ui/prep_branch.dart';
import 'package:tendra/ui/core/ui/week_day_row.dart';

import '../../helpers/pump_component.dart';

void main() {
  group('PrepTopic.fraction', () {
    test('is studied minutes divided by estimated minutes', () {
      const topic = PrepTopic(studiedMinutes: 45, estimatedMinutes: 90);
      expect(topic.fraction, 0.5);
    });

    test('never goes above a full segment', () {
      const topic = PrepTopic(studiedMinutes: 200, estimatedMinutes: 90);
      expect(topic.fraction, 1);
    });

    test('is empty when nothing is studied or there is no estimate', () {
      const untouched = PrepTopic(studiedMinutes: 0, estimatedMinutes: 90);
      const noEstimate = PrepTopic(studiedMinutes: 30, estimatedMinutes: 0);
      expect(untouched.fraction, 0);
      expect(noEstimate.fraction, 0);
    });
  });

  testWidgets('the prep branch draws one segment per topic', (tester) async {
    await pumpComponent(
      tester,
      onPage(
        const PrepBranch(
          topics: [
            PrepTopic(studiedMinutes: 45, estimatedMinutes: 90),
            PrepTopic(studiedMinutes: 90, estimatedMinutes: 90),
            PrepTopic(studiedMinutes: 0, estimatedMinutes: 60),
          ],
        ),
      ),
    );

    final fills = tester
        .widgetList<FractionallySizedBox>(find.byType(FractionallySizedBox))
        .map((fill) => fill.widthFactor)
        .toList();
    expect(fills, [0.5, 1.0, 0.0]);
  });

  group('WeekDayRow', () {
    const twoDone = [
      LoadSegmentData(minutes: 30, state: LoadState.done),
      LoadSegmentData(minutes: 30, state: LoadState.done),
    ];

    testWidgets('says planned and available minutes in words', (tester) async {
      await pumpComponent(
        tester,
        onPage(
          const WeekDayRow(
            weekday: 'Mon',
            date: '2',
            availableMinutes: 90,
            segments: twoDone,
            detail: '2 done',
          ),
        ),
      );

      expect(find.text('60 of 90 min'), findsOneWidget);
      expect(find.text('2 done'), findsOneWidget);
      expect(find.byType(LoadSegment), findsNWidgets(2));
    });

    testWidgets('sizes blocks by minutes out of that day\'s own time', (
      tester,
    ) async {
      await pumpComponent(
        tester,
        onPage(
          const WeekDayRow(
            weekday: 'Mon',
            date: '2',
            availableMinutes: 90,
            segments: twoDone,
            detail: '2 done',
          ),
        ),
      );

      // Two 30-minute blocks and 30 free minutes share the track 1 : 1 : 1.
      // (`.first` is the Expanded directly around each block.)
      for (final block in find.byType(LoadSegment).evaluate()) {
        final expanded = tester.widget<Expanded>(
          find
              .ancestor(
                of: find.byWidget(block.widget),
                matching: find.byType(Expanded),
              )
              .first,
        );
        expect(expanded.flex, 30);
      }
      expect(tester.widget<Spacer>(find.byType(Spacer)).flex, 30);

      final track = tester.getSize(
        find
            .ancestor(of: find.byType(Spacer), matching: find.byType(Row))
            .first,
      );
      final firstBlock = tester.getSize(find.byType(LoadSegment).first);
      // One third of the track, minus its share of the 2 px gap.
      expect(firstBlock.width, closeTo((track.width - 2) / 3, 0.5));
    });

    testWidgets('a full day leaves no free space and cannot overflow', (
      tester,
    ) async {
      await pumpComponent(
        tester,
        onPage(
          const WeekDayRow(
            weekday: 'Tue',
            date: '3',
            availableMinutes: 60,
            segments: twoDone,
            detail: '2 done',
          ),
        ),
      );

      expect(find.text('60 of 60 min'), findsOneWidget);
      expect(find.byType(Spacer), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('an unavailable day says so in words and has no blocks', (
      tester,
    ) async {
      await pumpComponent(
        tester,
        onPage(
          const WeekDayRow(weekday: 'Fri', date: '6', availableMinutes: 0),
        ),
      );

      expect(find.text('Unavailable'), findsOneWidget);
      expect(find.text('No study planned'), findsOneWidget);
      expect(find.byType(LoadSegment), findsNothing);
    });
  });

  group('DateDay', () {
    testWidgets('describes itself in words for screen readers', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpComponent(
        tester,
        onPage(
          const Row(
            children: [
              DateDay(weekday: 'Wed', date: '4', isToday: true),
              DateDay(weekday: 'Fri', date: '6', isUnavailable: true),
              DateDay(weekday: 'Sat', date: '7', hasStudy: false),
            ],
          ),
        ),
      );

      expect(find.bySemanticsLabel('Wed 4, today, study planned'), findsOne);
      expect(find.bySemanticsLabel('Fri 6, unavailable'), findsOne);
      expect(find.bySemanticsLabel('Sat 7'), findsOne);
      handle.dispose();
    });

    testWidgets('strikes through an unavailable date', (tester) async {
      await pumpComponent(
        tester,
        onPage(const DateDay(weekday: 'Fri', date: '6', isUnavailable: true)),
      );

      final date = tester.widget<Text>(find.text('6'));
      expect(date.style?.decoration, TextDecoration.lineThrough);
    });

    testWidgets('reports a tap', (tester) async {
      var taps = 0;
      await pumpComponent(
        tester,
        onPage(DateDay(weekday: 'Thu', date: '5', onTap: () => taps++)),
      );

      await tester.tap(find.text('5'));
      expect(taps, 1);
    });
  });

  group('ExamCountdown', () {
    testWidgets('shows the countdown, exam, date and prep in words', (
      tester,
    ) async {
      await pumpComponent(
        tester,
        onPage(
          const ExamCountdown(
            daysLeft: 8,
            examTitle: 'Biology Unit Test',
            dateLabel: 'Thursday, 12 November',
            topics: [PrepTopic(studiedMinutes: 45, estimatedMinutes: 90)],
            prepCaption: '50% of planned study time done',
          ),
        ),
      );

      expect(find.text('8'), findsOneWidget);
      expect(find.text('days to go'), findsOneWidget);
      expect(find.text('Biology Unit Test'), findsOneWidget);
      expect(find.text('Thursday, 12 November'), findsOneWidget);
      expect(find.text('50% of planned study time done'), findsOneWidget);
      expect(find.byType(PrepBranch), findsOneWidget);
    });

    testWidgets('uses the singular for one day and hides an empty branch', (
      tester,
    ) async {
      await pumpComponent(
        tester,
        onPage(
          const ExamCountdown(
            daysLeft: 1,
            examTitle: 'Chemistry Quiz',
            dateLabel: 'Saturday, 5 December',
          ),
        ),
      );

      expect(find.text('day to go'), findsOneWidget);
      expect(find.byType(PrepBranch), findsNothing);
    });
  });

  testWidgets('the Pip niche has the three Figma sizes', (tester) async {
    await pumpComponent(
      tester,
      onPage(
        const Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            PipNiche(),
            PipNiche(size: PipNicheSize.medium, pose: PipPose.reading),
            PipNiche(size: PipNicheSize.small, pose: PipPose.celebrating),
          ],
        ),
      ),
    );

    final sizes = tester
        .widgetList(find.byType(PipNiche))
        .map((niche) => tester.getSize(find.byWidget(niche)))
        .toList();
    expect(sizes, const [Size(168, 184), Size(112, 124), Size(64, 72)]);
  });
}
