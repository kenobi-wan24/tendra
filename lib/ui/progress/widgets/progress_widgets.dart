import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';
import 'package:tendra/ui/core/themes/tendra_tokens.dart';
import 'package:tendra/ui/core/ui/tendra_button.dart';
import 'package:tendra/ui/core/ui/tendra_status_mark.dart';
import 'package:tendra/ui/progress/view_models/progress_view_model.dart';

/// "Overview   History": text tabs, the chosen one bold and underlined.
class ProgressTabs extends StatelessWidget {
  const ProgressTabs({
    super.key,
    required this.showHistory,
    required this.onChanged,
  });

  final bool showHistory;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget tab(String label, bool value) {
      final selected = showHistory == value;
      return Semantics(
        button: true,
        selected: selected,
        child: InkWell(
          onTap: () => onChanged(value),
          borderRadius: BorderRadius.circular(8),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: TendraSize.minTouch),
            child: Padding(
              padding: const EdgeInsets.only(right: TendraSpace.s24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TendraText.label.copyWith(
                      color: selected
                          ? TendraColors.forest
                          : TendraColors.muted,
                      fontWeight: selected ? FontWeight.w700 : null,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    width: 24,
                    height: 2,
                    decoration: BoxDecoration(
                      color: selected ? TendraColors.forest : null,
                      borderRadius: BorderRadius.circular(1),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Row(children: [tab('Overview', false), tab('History', true)]);
  }
}

/// A big number with its unit beside it: "64%  prepared".
class BigFigure extends StatelessWidget {
  const BigFigure({
    super.key,
    required this.value,
    required this.unit,
    required this.line,
    this.onDark = false,
  });

  final String value;
  final String unit;

  /// Draw in light colours, for a forest card.
  final bool onDark;

  /// One sentence under the number.
  final String line;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: '$value $unit. $line',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.end,
            spacing: TendraSpace.s8,
            children: [
              Text(
                value,
                style: onDark
                    ? TendraText.numeralXL.copyWith(color: TendraColors.onDark)
                    : TendraText.numeralXL,
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  unit,
                  style: TendraText.body.copyWith(
                    color: onDark
                        ? TendraColors.onDarkMuted
                        : TendraColors.muted,
                  ),
                ),
              ),
            ],
          ),
          Text(
            line,
            style: onDark
                ? TendraText.bodyS.copyWith(color: TendraColors.onDark)
                : TendraText.bodyS,
          ),
        ],
      ),
    );
  }
}

/// "What do these mean?": opens the guide to Tendra's words.
class GuideLink extends StatelessWidget {
  const GuideLink({super.key, this.onDark = false});

  /// Draw as a light underlined link, for a forest card.
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    if (onDark) {
      return Align(
        alignment: Alignment.centerLeft,
        child: Semantics(
          button: true,
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () => showProgressGuide(context),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: TendraSize.minTouch),
              child: Align(
                alignment: Alignment.centerLeft,
                widthFactor: 1,
                child: Text(
                  'What do these mean?',
                  style: TendraText.label.copyWith(
                    color: TendraColors.onDark,
                    fontWeight: FontWeight.w700,
                    decoration: TextDecoration.underline,
                    decorationColor: TendraColors.onDark,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }
    return Align(
      alignment: Alignment.centerLeft,
      child: TendraQuietButton(
        label: 'What do these mean?',
        onPressed: () => showProgressGuide(context),
      ),
    );
  }
}

/// Seven slim bars, Monday to Sunday, scaled to the week's longest day.
/// Read out as one sentence.
class WeekBars extends StatelessWidget {
  const WeekBars({
    super.key,
    required this.week,
    required this.minutes,
    required this.today,
  });

  final List<DateTime> week;
  final List<int> minutes;
  final DateTime today;

  static const _height = 90.0;

  @override
  Widget build(BuildContext context) {
    final most = minutes.fold(0, (a, b) => a > b ? a : b);
    final parts = [
      for (final (i, day) in week.indexed)
        if (minutes[i] > 0)
          '${minutes[i]} min '
              '${day == today ? 'today' : DateFormat('EEEE').format(day)}',
    ];
    return Semantics(
      label: parts.isEmpty
          ? 'No study time this week.'
          : '${joinWords(parts)}.',
      excludeSemantics: true,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final (i, day) in week.indexed)
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 10,
                  height: minutes[i] == 0
                      ? 3
                      : (_height * minutes[i] / most).clamp(8.0, _height),
                  decoration: BoxDecoration(
                    color: minutes[i] == 0
                        ? TendraColors.line
                        : TendraColors.sage,
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
                const SizedBox(height: TendraSpace.s8),
                Text(
                  DateFormat('EEEEE').format(day),
                  style: TendraText.caption.copyWith(
                    color: day == today
                        ? TendraColors.forest
                        : TendraColors.muted,
                    fontWeight: day == today ? FontWeight.w800 : null,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

/// "a, b and c".
String joinWords(List<String> parts) {
  if (parts.length == 1) return parts.single;
  return '${parts.sublist(0, parts.length - 1).join(', ')} and ${parts.last}';
}

/// "Biology Unit Test ⌄": with two or more exams, opens a short list.
class ExamSwitch extends StatelessWidget {
  const ExamSwitch({
    super.key,
    required this.exams,
    required this.selected,
    required this.onChoose,
    this.onDark = false,
  });

  /// Draw in light colours, for a forest card.
  final bool onDark;

  final List<ExamProgress> exams;
  final ExamProgress selected;
  final ValueChanged<String> onChoose;

  @override
  Widget build(BuildContext context) {
    final title = Text(
      selected.item.exam.title,
      style: onDark
          ? TendraText.titleS.copyWith(color: TendraColors.onDark)
          : TendraText.titleS,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
    if (exams.length < 2) return title;
    return Semantics(
      button: true,
      label: '${selected.item.exam.title}. Change exam.',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => _choose(context),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: TendraSize.minTouch),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(child: title),
              const SizedBox(width: TendraSpace.s4),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                color: onDark ? TendraColors.onDark : TendraColors.forest,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _choose(BuildContext context) async {
    final id = await showModalBottomSheet<String>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            TendraSpace.page,
            0,
            TendraSpace.page,
            TendraSpace.s16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Show progress for', style: TendraText.section),
              const SizedBox(height: TendraSpace.s8),
              for (final exam in exams)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  minTileHeight: TendraSize.minTouch,
                  title: Text(exam.item.exam.title, style: TendraText.label),
                  subtitle: Text(
                    examWhen(exam.item.daysLeft),
                    style: TendraText.caption,
                  ),
                  trailing: exam.id == selected.id
                      ? const Icon(Icons.check, color: TendraColors.forest)
                      : null,
                  onTap: () => Navigator.pop(sheetContext, exam.id),
                ),
            ],
          ),
        ),
      ),
    );
    if (id != null) onChoose(id);
  }
}

/// "Exam in 8 days." / "Exam tomorrow." / "Exam today."
String examWhen(int daysLeft) => switch (daysLeft) {
  0 => 'Exam today.',
  1 => 'Exam tomorrow.',
  _ => 'Exam in $daysLeft days.',
};

/// The guide to Tendra's words (owner request, 9 Dec 2026: "many users
/// would be like huh? what leaves?"). Plain sentences, no new rules.
Future<void> showProgressGuide(BuildContext context) {
  Widget term(String word, String meaning, {Widget? mark}) => Padding(
    padding: const EdgeInsets.only(bottom: TendraSpace.s16),
    child: Semantics(
      container: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (mark != null) ...[mark, const SizedBox(width: TendraSpace.s12)],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  word,
                  style: TendraText.label.copyWith(
                    color: TendraColors.forest,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(meaning, style: TendraText.bodyS),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.85,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            TendraSpace.page,
            0,
            TendraSpace.page,
            TendraSpace.s24,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: const Text(
                  'How to read your progress',
                  style: TendraText.section,
                ),
              ),
              const SizedBox(height: TendraSpace.s16),
              term(
                'Prepared',
                'The minutes you studied, compared with the minutes you '
                    'estimated for your topics. 50% prepared means you have '
                    'studied half of the time you planned. It isn\'t a grade.',
              ),
              term(
                'Branch',
                'Each topic is one branch of the exam\'s tree. The solid part '
                    'is time you studied. The dotted part is time still to '
                    'study.',
              ),
              term(
                'Leaf',
                'A leaf grows each time you finish a session of 15 minutes '
                    'or more. One session grows one leaf. Today\'s leaves are '
                    'yellow. Leaves don\'t change your percentage.',
              ),
              term(
                'Marked complete',
                'You told Tendra you are done with a topic. Tendra never '
                    'marks a topic complete for you.',
              ),
              const SizedBox(height: TendraSpace.s8),
              const Text('Session marks', style: TendraText.titleS),
              const SizedBox(height: TendraSpace.s12),
              term(
                'Done',
                'You finished the session.',
                mark: const TendraStatusMark(TendraStatus.done),
              ),
              term(
                'Partly done',
                'You studied some of the planned time.',
                mark: const TendraStatusMark(TendraStatus.partlyDone),
              ),
              term(
                'Missed',
                'You confirmed the session didn\'t happen. Its work stays in '
                    'your plan.',
                mark: const TendraStatusMark(TendraStatus.missed),
              ),
              term(
                'Confirm',
                'The session\'s time passed without the timer. Tap it to say '
                    'what happened.',
                mark: const TendraStatusMark(TendraStatus.needsConfirmation),
              ),
              term(
                'Interrupted',
                'The app closed during the session. Tap it to say what '
                    'happened.',
                mark: const TendraStatusMark(TendraStatus.interrupted),
              ),
              const SizedBox(height: TendraSpace.s8),
              TendraSecondaryButton(
                label: 'Got it',
                onPressed: () => Navigator.pop(sheetContext),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
