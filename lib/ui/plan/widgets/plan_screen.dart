import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:tendra/routing/routes.dart';
import 'package:tendra/ui/availability/widgets/availability_format.dart';
import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';
import 'package:tendra/ui/core/themes/tendra_tokens.dart';
import 'package:tendra/ui/core/ui/date_day.dart';
import 'package:tendra/ui/core/ui/load_segment.dart';
import 'package:tendra/ui/core/ui/tendra_button.dart';
import 'package:tendra/ui/core/ui/tendra_page_header.dart';
import 'package:tendra/ui/core/ui/week_day_row.dart';
import 'package:tendra/ui/home/view_models/home_view_model.dart';
import 'package:tendra/ui/plan/view_models/schedule_view_model.dart';
import 'package:tendra/ui/plan/widgets/schedule_widgets.dart';

/// Plan tab ("Your plan", S10): the schedule, by day or by week.
///
///   DECEMBER 2026
///   Your *plan*
///   [Your exams] [Study times] [New plan]
///   ( Day | Week )
///   ‹  30 Nov – 6 Dec  ›
///   Mon Tue Wed Thu Fri Sat Sun      (day view: tap a date)
///   Friday, 4 December — sessions as rows
///
/// Exams and topics are one tap away under "Your exams" (owner decision,
/// 8 Dec 2026).
class PlanScreen extends ConsumerWidget {
  const PlanScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final schedule = ref.watch(scheduleProvider);
    final selection = ref.watch(scheduleSelectionProvider);
    final selectionNotifier = ref.read(scheduleSelectionProvider.notifier);
    final day = selection.day ?? schedule.today;
    final week = ScheduleData.weekOf(day);

    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          TendraSpace.page,
          TendraSpace.s16,
          TendraSpace.page,
          TendraSpace.s32,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TendraPageHeader(
              overline: DateFormat('MMMM y').format(day).toUpperCase(),
              title: 'Your',
              titleAccent: 'plan',
            ),
            const SizedBox(height: TendraSpace.s12),
            Wrap(
              spacing: TendraSpace.s8,
              runSpacing: TendraSpace.s8,
              children: [
                _PlanShortcut(
                  icon: Icons.menu_book_outlined,
                  label: 'Your exams',
                  onTap: () => context.push(Routes.exams),
                ),
                _PlanShortcut(
                  icon: Icons.schedule,
                  label: 'Study times',
                  onTap: () => context.push(Routes.availability),
                ),
                _PlanShortcut(
                  icon: Icons.autorenew,
                  label: 'New plan',
                  onTap: () => context.push(Routes.generatePlan),
                ),
              ],
            ),
            const SizedBox(height: TendraSpace.s24),
            if (schedule.isLoading)
              const Padding(
                padding: EdgeInsets.only(top: TendraSpace.s48),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (!schedule.hasAnySessions)
              const _NoPlanYet()
            else ...[
              _ViewToggle(
                showWeek: selection.showWeek,
                onChanged: selectionNotifier.showWeek,
              ),
              const SizedBox(height: TendraSpace.s16),
              _WeekNavigator(
                week: week,
                onPrevious: () => selectionNotifier.selectDay(
                  day.subtract(const Duration(days: 7)),
                ),
                onNext: () =>
                    selectionNotifier.selectDay(day.add(const Duration(days: 7))),
                onToday: day == schedule.today
                    ? null
                    : () => selectionNotifier.selectDay(schedule.today),
              ),
              const SizedBox(height: TendraSpace.s8),
              if (selection.showWeek)
                _WeekView(
                  schedule: schedule,
                  week: week,
                  onOpenDay: (date) {
                    selectionNotifier.selectDay(date);
                    selectionNotifier.showWeek(false);
                  },
                )
              else
                _DayView(
                  schedule: schedule,
                  week: week,
                  day: day,
                  onSelectDay: selectionNotifier.selectDay,
                ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A small outlined shortcut with an icon and words.
class _PlanShortcut extends StatelessWidget {
  const _PlanShortcut({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 18),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        foregroundColor: TendraColors.forest,
        backgroundColor: TendraColors.surface,
        side: const BorderSide(color: TendraColors.line, width: 1.5),
        minimumSize: const Size(0, TendraSize.minTouch),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(TendraRadius.button),
        ),
        textStyle: TendraText.label,
      ),
    );
  }
}

/// Before any plan was saved: what is missing and the way forward.
class _NoPlanYet extends StatelessWidget {
  const _NoPlanYet();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('No study plan yet', style: TendraText.section),
        const SizedBox(height: TendraSpace.s8),
        const Text(
          'Add an exam with its topics and set your study times. Then '
          'Tendra shapes a plan you review before it is saved.',
          style: TendraText.body,
        ),
        const SizedBox(height: TendraSpace.s24),
        TendraPrimaryButton(
          label: 'Generate study plan',
          icon: Icons.arrow_forward,
          onPressed: () => context.push(Routes.generatePlan),
        ),
      ],
    );
  }
}

/// "Day | Week". Two options with words; the chosen one is filled.
class _ViewToggle extends StatelessWidget {
  const _ViewToggle({required this.showWeek, required this.onChanged});

  final bool showWeek;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<bool>(
      segments: const [
        ButtonSegment(value: false, label: Text('Day')),
        ButtonSegment(value: true, label: Text('Week')),
      ],
      selected: {showWeek},
      onSelectionChanged: (values) => onChanged(values.first),
      showSelectedIcon: false,
      style: SegmentedButton.styleFrom(
        selectedBackgroundColor: TendraColors.forest,
        selectedForegroundColor: TendraColors.onDark,
        foregroundColor: TendraColors.forest,
        backgroundColor: TendraColors.surface,
        side: const BorderSide(color: TendraColors.line),
        textStyle: TendraText.label,
        minimumSize: const Size(0, TendraSize.minTouch),
      ),
    );
  }
}

/// "‹  30 Nov – 6 Dec  ›" with a "Today" link when away from today.
class _WeekNavigator extends StatelessWidget {
  const _WeekNavigator({
    required this.week,
    required this.onPrevious,
    required this.onNext,
    required this.onToday,
  });

  final List<DateTime> week;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback? onToday;

  @override
  Widget build(BuildContext context) {
    final label =
        '${DateFormat('d MMM').format(week.first)} – '
        '${DateFormat('d MMM').format(week.last)}';
    return Row(
      children: [
        IconButton(
          tooltip: 'Previous week',
          icon: const Icon(Icons.chevron_left, color: TendraColors.forest),
          onPressed: onPrevious,
        ),
        Expanded(
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TendraText.titleS,
          ),
        ),
        IconButton(
          tooltip: 'Next week',
          icon: const Icon(Icons.chevron_right, color: TendraColors.forest),
          onPressed: onNext,
        ),
        if (onToday != null)
          TextButton(
            onPressed: onToday,
            style: TextButton.styleFrom(
              foregroundColor: TendraColors.forest,
              textStyle: TendraText.label,
              minimumSize: const Size(TendraSize.minTouch, TendraSize.minTouch),
            ),
            child: const Text('Today'),
          ),
      ],
    );
  }
}

/// Day view: the date ruler, then the chosen day's sessions as rows.
class _DayView extends StatelessWidget {
  const _DayView({
    required this.schedule,
    required this.week,
    required this.day,
    required this.onSelectDay,
  });

  final ScheduleData schedule;
  final List<DateTime> week;
  final DateTime day;
  final ValueChanged<DateTime> onSelectDay;

  @override
  Widget build(BuildContext context) {
    final items = schedule.on(day);
    final minutes = items.fold(0, (sum, i) => sum + i.session.plannedMinutes);
    final available = schedule.availableMinutesOn(day);
    final upNextId = schedule.upNext?.session.id;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            for (final date in week)
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: DateDay(
                    weekday: DateFormat('E').format(date),
                    date: '${date.day}',
                    isToday: date == schedule.today,
                    isSelected: date == day,
                    isUnavailable:
                        schedule.availableMinutesOn(date) == 0 &&
                        schedule.on(date).isEmpty,
                    hasStudy: schedule.on(date).isNotEmpty,
                    onTap: () => onSelectDay(date),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: TendraSpace.s16),
        Semantics(
          header: true,
          child: Text(formatLongDate(day), style: TendraText.section),
        ),
        const SizedBox(height: TendraSpace.s4),
        Text(
          items.isEmpty
              ? (available == 0
                    ? 'You have no study time on this day.'
                    : 'No sessions on this day.')
              : '${items.length} '
                    '${items.length == 1 ? 'session' : 'sessions'}, '
                    '${formatStudyTime(minutes)} of study.',
          style: TendraText.bodyS,
        ),
        const SizedBox(height: TendraSpace.s16),
        for (final item in items)
          ScheduleSessionRow(
            item: item,
            isUpNext: item.session.id == upNextId,
          ),
      ],
    );
  }
}

/// Week view: each day's track (its available time) with sessions inside.
class _WeekView extends StatelessWidget {
  const _WeekView({
    required this.schedule,
    required this.week,
    required this.onOpenDay,
  });

  final ScheduleData schedule;
  final List<DateTime> week;
  final ValueChanged<DateTime> onOpenDay;

  @override
  Widget build(BuildContext context) {
    final total = [for (final d in week) ...schedule.on(d)];
    final minutes = total.fold(0, (sum, i) => sum + i.session.plannedMinutes);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          total.isEmpty
              ? 'No sessions this week.'
              : '${total.length} '
                    '${total.length == 1 ? 'session' : 'sessions'}, '
                    '${formatStudyTime(minutes)} of study this week. Tap a '
                    'day to see its sessions.',
          style: TendraText.bodyS,
        ),
        const SizedBox(height: TendraSpace.s8),
        for (final date in week)
          InkWell(
            onTap: () => onOpenDay(date),
            child: WeekDayRow(
              weekday: DateFormat('E').format(date),
              date: '${date.day}',
              // The track is the day's own available time (D2). A day with
              // sessions but no study time left still shows its sessions.
              availableMinutes: _trackMinutes(date),
              isToday: date == schedule.today,
              segments: [
                for (final item in schedule.on(date))
                  LoadSegmentData(
                    minutes: item.session.plannedMinutes,
                    state: loadStateFor(item.status),
                  ),
              ],
              detail: _detail(date),
            ),
          ),
      ],
    );
  }

  int _trackMinutes(DateTime date) {
    final available = schedule.availableMinutesOn(date);
    final planned = schedule
        .on(date)
        .fold(0, (sum, i) => sum + i.session.plannedMinutes);
    return available >= planned ? available : planned;
  }

  /// The day's sessions in words, e.g. "2 planned, 1 done".
  String? _detail(DateTime date) {
    final items = schedule.on(date);
    if (items.isEmpty) return null;
    final counts = <String, int>{};
    for (final item in items) {
      counts[item.statusText] = (counts[item.statusText] ?? 0) + 1;
    }
    return [
      for (final entry in counts.entries)
        '${entry.value} ${entry.key.toLowerCase().split('.').first}',
    ].join(', ');
  }
}
