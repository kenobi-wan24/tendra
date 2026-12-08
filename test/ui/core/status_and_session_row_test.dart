import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tendra/ui/core/ui/session_row.dart';
import 'package:tendra/ui/core/ui/tendra_button.dart';
import 'package:tendra/ui/core/ui/tendra_status_mark.dart';

import '../../helpers/pump_component.dart';

/// House rule under test: status is always a mark plus words.
void main() {
  test('every status has its own mark and its own words', () {
    final words = TendraStatus.values.map((status) => status.words).toSet();
    final marks = TendraStatus.values.map((status) => status.asset).toSet();

    expect(words.length, TendraStatus.values.length);
    expect(marks.length, TendraStatus.values.length);
    expect(words.every((text) => text.trim().isNotEmpty), isTrue);
  });

  testWidgets('a status label shows the mark and the words together', (
    tester,
  ) async {
    await pumpComponent(
      tester,
      onPage(
        Column(
          children: [
            for (final status in TendraStatus.values) TendraStatusLabel(status),
          ],
        ),
      ),
    );

    for (final status in TendraStatus.values) {
      expect(find.text(status.words), findsOneWidget);
    }
    expect(
      find.byType(TendraStatusMark),
      findsNWidgets(TendraStatus.values.length),
    );
  });

  testWidgets('a status label can carry more detail in its words', (
    tester,
  ) async {
    await pumpComponent(
      tester,
      onPage(
        const TendraStatusLabel(
          TendraStatus.moved,
          text: 'Moved here from Tue, 4:00 PM',
        ),
      ),
    );

    expect(find.text('Moved here from Tue, 4:00 PM'), findsOneWidget);
    expect(find.text('Moved'), findsNothing);
  });

  testWidgets('a session row shows time, topic, exam, mark and status words', (
    tester,
  ) async {
    await pumpComponent(
      tester,
      onPage(
        const SessionRow(
          time: '2:00 PM',
          duration: '30 min',
          topic: 'Mole Concept',
          exam: 'Chemistry Quiz',
          status: TendraStatus.interrupted,
          statusText: 'Interrupted at 12 of 30 min',
        ),
      ),
    );

    expect(find.text('2:00 PM'), findsOneWidget);
    expect(find.text('30 min'), findsOneWidget);
    expect(find.text('Mole Concept'), findsOneWidget);
    expect(find.text('Chemistry Quiz'), findsOneWidget);
    expect(find.text('Interrupted at 12 of 30 min'), findsOneWidget);
    expect(find.byType(TendraStatusMark), findsOneWidget);
    // Only the "up next" row has a button.
    expect(find.byType(TendraPrimaryButton), findsNothing);
  });

  testWidgets('a session row falls back to the status\'s own words', (
    tester,
  ) async {
    await pumpComponent(
      tester,
      onPage(
        const SessionRow(
          time: '7:00 PM',
          duration: '30 min',
          topic: 'Stoichiometry',
          exam: 'Chemistry Quiz',
          status: TendraStatus.planned,
        ),
      ),
    );

    expect(find.text('Planned'), findsOneWidget);
  });

  testWidgets('a partly done row draws the minutes track', (tester) async {
    await pumpComponent(
      tester,
      onPage(
        const SessionRow(
          time: '11:00 AM',
          duration: '30 min',
          topic: 'Cell Structure',
          exam: 'Biology Unit Test',
          status: TendraStatus.partlyDone,
          statusText: 'Partly done, 15 of 30 min',
          minutesDone: 15,
          minutesPlanned: 30,
        ),
      ),
    );

    final fill = tester.widget<FractionallySizedBox>(
      find.byType(FractionallySizedBox),
    );
    expect(fill.widthFactor, 0.5);
  });

  testWidgets('the up next row holds the start button', (tester) async {
    var started = 0;
    await pumpComponent(
      tester,
      onPage(
        SessionRow(
          time: '4:00 PM',
          duration: '30 min',
          topic: 'Cell Division',
          exam: 'Biology Unit Test',
          status: TendraStatus.planned,
          isUpNext: true,
          onStart: () => started++,
        ),
      ),
    );

    expect(find.text('Planned, up next'), findsOneWidget);
    await tester.tap(find.text('Start session'));
    expect(started, 1);
  });

  testWidgets('a session row survives very large system text', (tester) async {
    await pumpComponent(
      tester,
      onPage(
        SingleChildScrollView(
          child: SessionRow(
            time: '11:00 AM',
            duration: '30 min',
            topic: 'Atomic Structure and the Periodic Table',
            exam: 'Chemistry Quiz',
            status: TendraStatus.moved,
            statusText: 'Moved here from Tue, 4:00 PM',
            isUpNext: true,
            onStart: () {},
          ),
        ),
      ),
      textScale: 2,
    );

    // A layout overflow would be reported as an exception.
    expect(tester.takeException(), isNull);
  });
}
