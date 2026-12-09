import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:tendra/domain/models/availability.dart';
import 'package:tendra/domain/models/date_key.dart';
import 'package:tendra/domain/models/recovery_proposal.dart';
import 'package:tendra/domain/models/study_session.dart';
import 'package:tendra/domain/scheduling/recovery_planner.dart';
import 'package:tendra/routing/routes.dart';
import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';
import 'package:tendra/ui/core/themes/tendra_tokens.dart';
import 'package:tendra/ui/core/ui/form_widgets.dart';
import 'package:tendra/ui/core/ui/tendra_button.dart';
import 'package:tendra/ui/core/ui/tendra_page_header.dart';
import 'package:tendra/ui/core/ui/tendra_status_mark.dart';
import 'package:tendra/ui/recovery/view_models/recovery_view_model.dart';
import 'package:tendra/ui/recovery/widgets/recovery_painters.dart';

/// Find new times: the recovery review (MVP steps 10–11, DEC-001 M19,
/// M24). Built to the approved Figma design, Concept A "The bend"
/// (frames A1, A2, A4, A5 and A6).
///
/// Nothing changes until Accept. "Not now" changes nothing and keeps the
/// proposal pending. "Don't move these sessions" rejects, only after the
/// "Keep your current plan?" dialog.
class RecoveryScreen extends ConsumerStatefulWidget {
  const RecoveryScreen({super.key});

  @override
  ConsumerState<RecoveryScreen> createState() => _RecoveryScreenState();
}

class _RecoveryScreenState extends ConsumerState<RecoveryScreen> {
  RecoveryReviewViewModel get _vm =>
      ref.read(recoveryReviewViewModelProvider.notifier);

  void _leave() => context.canPop() ? context.pop() : context.go(Routes.home);

  Future<void> _confirmReject(String proposalId) async {
    final keep = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: TendraColors.surface,
        title: const Text('Keep your current plan?', style: TendraText.section),
        content: const Text(
          'Tendra won\'t move these sessions. Your current schedule will '
          'stay as it is, and the unfinished work will remain in your plan.',
          style: TendraText.body,
        ),
        actionsAlignment: MainAxisAlignment.center,
        actionsOverflowDirection: VerticalDirection.down,
        actionsOverflowButtonSpacing: TendraSpace.s8,
        actions: [
          TendraPrimaryButton(
            label: 'Keep current plan',
            onPressed: () => Navigator.pop(dialogContext, true),
          ),
          TendraQuietButton(
            label: 'Go back',
            onPressed: () => Navigator.pop(dialogContext, false),
          ),
        ],
      ),
    );
    if (!(keep ?? false)) return;
    final saved = await _vm.reject(proposalId);
    if (saved && mounted) _leave();
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(recoveryDataProvider);
    final state = ref.watch(recoveryReviewViewModelProvider);

    if (data != null &&
        state.proposalId == null &&
        !state.isOpening &&
        !state.nothingToMove &&
        state.errorMessage == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _vm.open(data);
      });
    }

    RecoveryProposal? proposal;
    if (data != null && state.proposalId != null) {
      for (final p in data.proposals) {
        if (p.id == state.proposalId) proposal = p;
      }
    }

    final Widget body;
    if (data == null || (proposal == null && !state.nothingToMove)) {
      body = _Loading(error: state.errorMessage, onBack: _leave);
    } else if (state.nothingToMove || proposal == null) {
      body = _NothingToMove(onBack: _leave);
    } else if (proposal.status == RecoveryStatus.accepted ||
        proposal.status == RecoveryStatus.modified) {
      body = _AcceptedView(data: data, proposal: proposal);
    } else if (proposal.status != RecoveryStatus.pending) {
      body = _NoLongerOpen(onBack: _leave);
    } else {
      body = _ReviewView(
        data: data,
        proposal: proposal,
        state: state,
        onBack: _leave,
        onAccept: () => _vm.accept(data, proposal!),
        onNotNow: _leave,
        onReject: () => _confirmReject(proposal!.id),
      );
    }
    return Scaffold(body: SafeArea(child: body));
  }
}

// ---------------------------------------------------------------------------
// Words and times

final _day = DateFormat('EEE d'); // Thu 10
final _dayLong = DateFormat('EEEE d'); // Thursday 10
final _time = DateFormat('h:mm a'); // 4:00 PM
final _clock = DateFormat('h:mm'); // 4:00

/// "4:00 – 4:30 PM", or "11:30 AM – 12:15 PM" across noon.
String _range(DateTime start, DateTime end) {
  final samePeriod = (start.hour < 12) == (end.hour < 12);
  return samePeriod
      ? '${_clock.format(start)} – ${_time.format(end)}'
      : '${_time.format(start)} – ${_time.format(end)}';
}

String _minutes(int m) => '$m min';

/// Where an item's work came from: its Before line and note.
({String when, String note, bool missed}) _before(
  RecoveryData data,
  List<String> sourceIds,
  int unfinished,
) {
  final sources = [for (final id in sourceIds) ?data.sessionById(id)]
    ..sort((a, b) => a.plannedStart.compareTo(b.plannedStart));
  final missed =
      sources.isNotEmpty &&
      sources.every((s) => s.status == SessionStatus.missed);
  final anyMissed = sources.any((s) => s.status == SessionStatus.missed);
  final String when;
  if (sources.isEmpty) {
    when = 'Earlier';
  } else if (sources.length == 1) {
    when =
        '${_day.format(sources.first.plannedStart)}, '
        '${_time.format(sources.first.plannedStart)}';
  } else {
    final sameDay = sources.every(
      (s) =>
          DateKey.dateOnly(s.plannedStart) ==
          DateKey.dateOnly(sources.first.plannedStart),
    );
    when = sameDay
        ? '${_day.format(sources.first.plannedStart)}, '
              '${sources.length} sessions'
        : '${sources.length} sessions';
  }
  final note = missed
      ? 'Missed, ${_minutes(unfinished)}'
      : anyMissed
      ? '${_minutes(unfinished)} left'
      : 'Partly done, ${_minutes(unfinished)} left';
  return (when: when, note: note, missed: anyMissed);
}

// ---------------------------------------------------------------------------
// A1 / A6: the review

class _ReviewView extends ConsumerWidget {
  const _ReviewView({
    required this.data,
    required this.proposal,
    required this.state,
    required this.onBack,
    required this.onAccept,
    required this.onNotNow,
    required this.onReject,
  });

  final RecoveryData data;
  final RecoveryProposal proposal;
  final RecoveryReviewState state;
  final VoidCallback onBack;
  final VoidCallback onAccept;
  final VoidCallback onNotNow;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vm = ref.read(recoveryReviewViewModelProvider.notifier);
    final items = vm.itemsOf(proposal);
    final plan = RecoveryPlan(
      items: [for (final i in items) i.item],
      unfit: proposal.unfit,
    );
    final moved = plan.movedSessionCount;
    final waiting = plan.unfitSessionCount;
    final error = state.errorMessage;

    // Items grouped by their new day, earliest first.
    final order = [for (var i = 0; i < items.length; i++) i]
      ..sort((a, b) => items[a].item.start.compareTo(items[b].item.start));
    final byDay = <DateTime, List<int>>{};
    for (final i in order) {
      byDay.putIfAbsent(DateKey.dateOnly(items[i].item.start), () => []).add(i);
    }

    final sentence = [
      if (moved > 0)
        '$moved ${moved == 1 ? 'session gets a new time' : 'sessions get new times'} before '
            '${moved == 1 ? 'its exam' : 'their exams'}.',
      if (waiting > 0) '$waiting can\'t fit yet.',
    ].join(' ');

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        TendraSpace.page,
        TendraSpace.s16,
        TendraSpace.page,
        TendraSpace.s32,
      ),
      children: [
        TendraPageHeader(
          overline: 'PLAN ADJUSTMENT',
          title: 'Find new times',
          onBack: onBack,
        ),
        if (proposal.changeReason != null) ...[
          const SizedBox(height: TendraSpace.s16),
          _UpdatedNotice(times: state.updatedTimes),
        ],
        const SizedBox(height: TendraSpace.s24),
        Semantics(
          header: true,
          child: Text(
            'Your week, gently rearranged.',
            style: TendraText.headline.copyWith(fontSize: 32, height: 1.12),
          ),
        ),
        const SizedBox(height: TendraSpace.s8),
        Text(sentence, style: TendraText.body),
        const SizedBox(height: TendraSpace.s16),
        _WeekPath(data: data, plan: plan),
        const SizedBox(height: TendraSpace.s8),
        const _Legend(),
        const SizedBox(height: TendraSpace.s24),
        _Summary(plan: plan),
        for (final entry in byDay.entries) ...[
          const SizedBox(height: TendraSpace.s24),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                _dayLong.format(entry.key),
                style: TendraText.section.copyWith(fontSize: 20),
              ),
              const SizedBox(width: TendraSpace.s8),
              Text(
                entry.value.length == 1
                    ? '1 session'
                    : '${entry.value.length} sessions',
                style: TendraText.caption,
              ),
            ],
          ),
          for (final i in entry.value) ...[
            const SizedBox(height: TendraSpace.s12),
            state.editingIndex == i
                ? _ChangePanel(
                    data: data,
                    items: items,
                    index: i,
                    onUse: (start) => vm.chooseTime(i, start),
                    onCancel: vm.cancelEditing,
                  )
                : _MoveCard(
                    data: data,
                    entry: items[i],
                    onChange: state.isWorking ? null : () => vm.startEditing(i),
                  ),
          ],
        ],
        for (final unfit in proposal.unfit) ...[
          const SizedBox(height: TendraSpace.s24),
          _WaitingCard(data: data, unfit: unfit),
        ],
        const SizedBox(height: TendraSpace.s32),
        const Row(
          children: [
            Icon(
              Icons.schedule_rounded,
              size: 16,
              color: TendraColors.forestLight,
            ),
            SizedBox(width: TendraSpace.s8),
            Expanded(
              child: Text(
                'Nothing changes until you accept.',
                style: TendraText.caption,
              ),
            ),
          ],
        ),
        const SizedBox(height: TendraSpace.s12),
        if (error != null) FormErrorMessage(message: error),
        if (items.isNotEmpty)
          TendraPrimaryButton(
            label: 'Accept new times',
            isLoading: state.isWorking,
            loadingLabel: 'Checking the times…',
            onPressed: onAccept,
          ),
        const SizedBox(height: TendraSpace.s8),
        Center(
          child: TendraQuietButton(
            label: 'Not now, keep my plan',
            underline: false,
            onPressed: state.isWorking ? null : onNotNow,
          ),
        ),
        Center(
          child: TendraQuietButton(
            label: 'Don\'t move these sessions',
            onPressed: state.isWorking ? null : onReject,
          ),
        ),
      ],
    );
  }
}

/// A6: Accept found a time that is no longer free. Nothing was saved.
class _UpdatedNotice extends StatelessWidget {
  const _UpdatedNotice({required this.times});

  final List<DateTime> times;

  @override
  Widget build(BuildContext context) {
    final title = times.length > 1
        ? '${times.length} times were updated'
        : 'One time was updated';
    final which = times.isEmpty
        ? 'A time you saw isn\'t free anymore.'
        : '${[for (final t in times) '${_day.format(t)} ${_time.format(t)}'].join(' and ')} '
              '${times.length > 1 ? 'aren\'t' : 'isn\'t'} free anymore.';
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(TendraSpace.s16),
        decoration: BoxDecoration(
          color: TendraColors.mint,
          borderRadius: BorderRadius.circular(TendraRadius.card),
          border: Border.all(color: TendraColors.forestLight),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.refresh_rounded,
              size: 20,
              color: TendraColors.forest,
            ),
            const SizedBox(width: TendraSpace.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TendraText.titleS),
                  const SizedBox(height: TendraSpace.s4),
                  Text(
                    '$which Check the new times, then accept again. Nothing '
                    'was saved yet.',
                    style: TendraText.bodyS,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The week path drawing (A1), summarised for screen readers.
class _WeekPath extends StatelessWidget {
  const _WeekPath({
    required this.data,
    required this.plan,
    this.settled = false,
  });

  final RecoveryData data;
  final RecoveryPlan plan;
  final bool settled;

  @override
  Widget build(BuildContext context) {
    final today = DateKey.dateOnly(data.now);
    final sourceDays = <String, DateTime>{};
    for (final id in {
      for (final i in plan.items) ...i.sourceSessionIds,
      for (final u in plan.unfit) ...u.sourceSessionIds,
    }) {
      final s = data.sessionById(id);
      if (s != null) sourceDays[id] = DateKey.dateOnly(s.plannedStart);
    }
    final newDays = [for (final i in plan.items) DateKey.dateOnly(i.start)];
    final allDays = [...sourceDays.values, ...newDays, today];
    var first = allDays.reduce((a, b) => a.isBefore(b) ? a : b);
    var last = allDays.reduce((a, b) => a.isAfter(b) ? a : b);

    // The nearest exam after the new times, if it is close, gets a flag.
    DateTime? examDay;
    for (final exam in data.exams) {
      final d = DateKey.dateOnly(exam.examDate);
      if (d.isBefore(last) || d.isBefore(today)) continue;
      if (examDay == null || d.isBefore(examDay)) examDay = d;
    }
    if (examDay != null && examDay.difference(last).inDays <= 2) {
      last = examDay;
    } else {
      examDay = null;
    }
    // Keep the drawing readable: at most 10 days.
    if (last.difference(first).inDays > 9) {
      first = last.subtract(const Duration(days: 9));
    }
    final days = [
      for (
        var d = first;
        !d.isAfter(last);
        d = DateTime(d.year, d.month, d.day + 1)
      )
        d,
    ];
    int indexOf(DateTime d) {
      final i = days.indexOf(DateKey.dateOnly(d));
      return i < 0 ? 0 : i;
    }

    final moves = <PathMove>[
      for (final item in plan.items)
        () {
          final firstSource = item.sourceSessionIds.isEmpty
              ? null
              : data.sessionById(item.sourceSessionIds.first);
          return PathMove(
            fromDay: firstSource == null
                ? 0
                : indexOf(firstSource.plannedStart),
            toDay: indexOf(item.start),
            fromMissed: firstSource?.status == SessionStatus.missed,
          );
        }(),
      if (!settled)
        for (final unfit in plan.unfit)
          () {
            final firstSource = unfit.sourceSessionIds.isEmpty
                ? null
                : data.sessionById(unfit.sourceSessionIds.first);
            return PathMove(
              fromDay: firstSource == null
                  ? 0
                  : indexOf(firstSource.plannedStart),
              toDay: null,
              fromMissed: firstSource?.status == SessionStatus.missed,
            );
          }(),
    ];

    final summary = settled
        ? 'Your sessions now have their new times.'
        : '${plan.items.length} sessions move to new days'
              '${plan.unfit.isEmpty ? '' : '. ${plan.unfit.length} can\'t fit yet'}.';
    return Semantics(
      label: summary,
      excludeSemantics: true,
      child: SizedBox(
        height: 150,
        width: double.infinity,
        child: CustomPaint(
          painter: WeekPathPainter(
            dayLabels: [for (final d in days) _day.format(d)],
            todayIndex: days.contains(today) ? days.indexOf(today) : null,
            examIndex: examDay == null ? null : days.indexOf(examDay),
            moves: moves,
            settled: settled,
          ),
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    Widget item(Widget mark, String label) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        const SizedBox(width: TendraSpace.s4),
        Text(label, style: TendraText.caption),
      ],
    );
    return ExcludeSemantics(
      child: Wrap(
        spacing: TendraSpace.s16,
        runSpacing: TendraSpace.s4,
        children: [
          item(const TendraStatusMark(TendraStatus.missed, size: 14), 'Before'),
          item(
            Container(
              width: 12,
              height: 12,
              decoration: const BoxDecoration(
                color: TendraColors.forest,
                shape: BoxShape.circle,
              ),
            ),
            'New time',
          ),
          item(
            const SizedBox(
              width: 14,
              height: 14,
              child: CustomPaint(painter: DashedBorderPainter(radius: 7)),
            ),
            'Can\'t fit yet',
          ),
        ],
      ),
    );
  }
}

/// "63 min, 4 sessions, new times" | "30 min, 1 session, can't fit yet".
class _Summary extends StatelessWidget {
  const _Summary({required this.plan});

  final RecoveryPlan plan;

  @override
  Widget build(BuildContext context) {
    Widget column(int minutes, String label, Color color) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _minutes(minutes),
            style: TendraText.numeralL.copyWith(fontSize: 28, color: color),
          ),
          Text(label, style: TendraText.caption),
        ],
      ),
    );
    final moved = plan.movedSessionCount;
    final waiting = plan.unfitSessionCount;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          column(
            plan.movedMinutes,
            '$moved ${moved == 1 ? 'session' : 'sessions'}, new times',
            TendraColors.forest,
          ),
          if (waiting > 0) ...[
            const VerticalDivider(color: TendraColors.line, width: 24),
            column(
              plan.unfitMinutes,
              '$waiting ${waiting == 1 ? 'session' : 'sessions'}, can\'t fit yet',
              TendraColors.bark,
            ),
          ],
        ],
      ),
    );
  }
}

const _cardShape = BorderRadius.only(
  topLeft: Radius.circular(18),
  topRight: Radius.circular(30),
  bottomLeft: Radius.circular(18),
  bottomRight: Radius.circular(18),
);

/// Before → New, side by side (the approved move card).
class _MoveCard extends StatelessWidget {
  const _MoveCard({
    required this.data,
    required this.entry,
    required this.onChange,
  });

  final RecoveryData data;
  final ProposalItem entry;
  final VoidCallback? onChange;

  @override
  Widget build(BuildContext context) {
    final item = entry.item;
    final topic = data.topicName(item.topicId);
    final before = _before(data, item.sourceSessionIds, item.unfinishedMinutes);
    final padded = item.plannedMinutes > item.unfinishedMinutes;
    final note = entry.changed
        ? 'You chose this time.'
        : padded
        ? 'Planned as ${_minutes(item.plannedMinutes)}, the shortest '
              'session. Only the minutes you study count.'
        : null;

    return Semantics(
      container: true,
      label:
          '$topic. Before: ${before.when}, ${before.note}. New: '
          '${_dayLong.format(item.start)}, ${_range(item.start, item.end)}.',
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 14),
        decoration: BoxDecoration(
          color: TendraColors.surface,
          borderRadius: _cardShape,
          border: Border.all(
            color: entry.changed ? TendraColors.forestLight : TendraColors.line,
            width: entry.changed ? 1.5 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: ExcludeSemantics(
                    child: Text(topic, style: TendraText.titleS),
                  ),
                ),
                TendraQuietButton(label: 'Change', onPressed: onChange),
              ],
            ),
            ExcludeSemantics(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Before',
                          style: TendraText.caption.copyWith(
                            color: TendraColors.bark,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            TendraStatusMark(
                              before.missed
                                  ? TendraStatus.missed
                                  : TendraStatus.partlyDone,
                              size: 16,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                before.when,
                                style: TendraText.bodyS.copyWith(
                                  color: TendraColors.bark,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Text(before.note, style: TendraText.caption),
                      ],
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    child: Icon(
                      Icons.arrow_forward_rounded,
                      size: 20,
                      color: TendraColors.sage,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      color: TendraColors.mint,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'New',
                          style: TendraText.caption.copyWith(
                            color: TendraColors.forestLight,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          _day.format(item.start),
                          style: TendraText.section.copyWith(fontSize: 19),
                        ),
                        Text(
                          _range(item.start, item.end),
                          style: TendraText.caption.copyWith(
                            color: TendraColors.forest,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (note != null) ...[
              const SizedBox(height: TendraSpace.s8),
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Text(note, style: TendraText.caption),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A2: choose another free time, inline. Nothing is saved until Accept.
class _ChangePanel extends StatefulWidget {
  const _ChangePanel({
    required this.data,
    required this.items,
    required this.index,
    required this.onUse,
    required this.onCancel,
  });

  final RecoveryData data;
  final List<ProposalItem> items;
  final int index;
  final ValueChanged<DateTime> onUse;
  final VoidCallback onCancel;

  @override
  State<_ChangePanel> createState() => _ChangePanelState();
}

class _ChangePanelState extends State<_ChangePanel> {
  late final List<DateTime> _starts;
  DateTime? _day0;
  DateTime? _choice;

  RecoveryItem get _item => widget.items[widget.index].item;

  @override
  void initState() {
    super.initState();
    final data = widget.data;
    final examDate = data.examDates[_item.examId] ?? _item.start;
    _starts = RecoveryPlanner.alternativeStarts(
      now: data.now,
      items: [for (final i in widget.items) i.item],
      index: widget.index,
      examDate: examDate,
      weekly: data.weekly,
      exceptions: data.exceptions,
      sessions: data.sessions,
      limit: 12,
    );
    if (_starts.isNotEmpty) {
      _day0 = DateKey.dateOnly(_starts.first);
      _choice = _starts.first;
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final item = _item;
    final topic = data.topicName(item.topicId);
    final before = _before(data, item.sourceSessionIds, item.unfinishedMinutes);
    final days = <DateTime>{for (final s in _starts) DateKey.dateOnly(s)};
    final examDay = data.examDates[item.examId];
    final selectedDay = _day0;
    final onDay = [
      for (final s in _starts)
        if (DateKey.dateOnly(s) == selectedDay) s,
    ];
    final choice = _choice;

    return Container(
      padding: const EdgeInsets.all(TendraSpace.s16),
      decoration: BoxDecoration(
        color: TendraColors.surface,
        borderRadius: _cardShape,
        border: Border.all(color: TendraColors.forestLight, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(topic, style: TendraText.titleS)),
              Text(_minutes(item.plannedMinutes), style: TendraText.caption),
            ],
          ),
          const SizedBox(height: TendraSpace.s4),
          Text(
            'Before: ${before.when}. ${before.note}.',
            style: TendraText.bodyS.copyWith(
              color: TendraColors.bark,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: TendraSpace.s12),
          if (_starts.isEmpty)
            const Text(
              'There is no other free time before the exam. Add study time to '
              'get more choices.',
              style: TendraText.body,
            )
          else ...[
            Wrap(
              spacing: TendraSpace.s8,
              runSpacing: TendraSpace.s8,
              children: [
                for (final d in days)
                  _DayTile(
                    day: d,
                    note:
                        '${_starts.where((s) => DateKey.dateOnly(s) == d).length} '
                        '${_starts.where((s) => DateKey.dateOnly(s) == d).length == 1 ? 'time' : 'times'}',
                    selected: d == selectedDay,
                    onTap: () => setState(() {
                      _day0 = d;
                      _choice = _starts.firstWhere(
                        (s) => DateKey.dateOnly(s) == d,
                      );
                    }),
                  ),
                if (examDay != null)
                  _DayTile(day: examDay, note: 'Exam', selected: false),
              ],
            ),
            if (selectedDay != null) ...[
              const SizedBox(height: TendraSpace.s16),
              _DayTrack(
                data: data,
                day: selectedDay,
                items: widget.items,
                index: widget.index,
                choice: choice,
              ),
            ],
            const SizedBox(height: TendraSpace.s12),
            RadioGroup<DateTime>(
              groupValue: choice,
              onChanged: (value) => setState(() => _choice = value),
              child: Column(
                children: [
                  for (final s in onDay)
                    Padding(
                      padding: const EdgeInsets.only(bottom: TendraSpace.s8),
                      child: _TimeOption(
                        start: s,
                        minutes: item.plannedMinutes,
                        selected: s == choice,
                        onTap: () => setState(() => _choice = s),
                      ),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: TendraSpace.s4),
          Row(
            children: [
              if (choice != null)
                TendraSecondaryButton(
                  label: 'Use ${_time.format(choice)}',
                  expand: false,
                  onPressed: () => widget.onUse(choice),
                ),
              const SizedBox(width: TendraSpace.s8),
              TendraQuietButton(
                label: 'Cancel',
                underline: false,
                onPressed: widget.onCancel,
              ),
            ],
          ),
          const SizedBox(height: TendraSpace.s8),
          const Text(
            'Only free times before the exam are shown.',
            style: TendraText.caption,
          ),
        ],
      ),
    );
  }
}

class _DayTile extends StatelessWidget {
  const _DayTile({
    required this.day,
    required this.note,
    required this.selected,
    this.onTap,
  });

  final DateTime day;
  final String note;
  final bool selected;

  /// Null for the exam day: it can't be chosen.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final disabled = onTap == null;
    final fg = selected ? TendraColors.onDark : TendraColors.muted;
    final tile = Container(
      constraints: const BoxConstraints(
        minWidth: 64,
        minHeight: TendraSize.minTouch,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: selected ? TendraColors.forest : null,
        borderRadius: BorderRadius.circular(14),
        border: selected ? null : Border.all(color: TendraColors.line),
      ),
      child: Column(
        children: [
          Text(
            DateFormat('EEE').format(day),
            style: TendraText.caption.copyWith(
              color: fg,
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(
            '${day.day}',
            style: TendraText.section.copyWith(
              fontSize: 22,
              color: selected
                  ? TendraColors.onDark
                  : (disabled ? TendraColors.muted : TendraColors.forest),
            ),
          ),
          Text(note, style: TendraText.caption.copyWith(color: fg)),
        ],
      ),
    );
    return Semantics(
      button: !disabled,
      selected: selected,
      enabled: !disabled,
      label: disabled
          ? '${_dayLong.format(day)}, exam day, can\'t be chosen'
          : '${_dayLong.format(day)}, $note',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: tile,
      ),
    );
  }
}

class _TimeOption extends StatelessWidget {
  const _TimeOption({
    required this.start,
    required this.minutes,
    required this.selected,
    required this.onTap,
  });

  final DateTime start;
  final int minutes;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final end = start.add(Duration(minutes: minutes));
    return Material(
      color: selected ? TendraColors.mint : TendraColors.ivory,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: selected ? TendraColors.sage : TendraColors.line,
          width: selected ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          child: Row(
            children: [
              Radio<DateTime>(value: start),
              Text(
                _range(start, end),
                style: TendraText.label.copyWith(color: TendraColors.forest),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The chosen day's study time, with what is already in it (A2).
class _DayTrack extends StatelessWidget {
  const _DayTrack({
    required this.data,
    required this.day,
    required this.items,
    required this.index,
    required this.choice,
  });

  final RecoveryData data;
  final DateTime day;
  final List<ProposalItem> items;
  final int index;
  final DateTime? choice;

  @override
  Widget build(BuildContext context) {
    final windows = windowsOnDate(day, data.weekly, data.exceptions);
    if (windows.isEmpty) return const SizedBox.shrink();
    final from = windows.map((w) => w.start).reduce((a, b) => a < b ? a : b);
    final to = windows.map((w) => w.end).reduce((a, b) => a > b ? a : b);
    int minuteOf(DateTime t) => t.difference(day).inMinutes;
    final blocks = <TrackBlock>[
      for (final s in data.sessions)
        if (DateKey.dateOnly(s.plannedStart) == day)
          TrackBlock(
            minuteOf(s.plannedStart),
            minuteOf(s.plannedEnd),
            TrackBlockKind.planned,
          ),
      for (final (i, entry) in items.indexed)
        if (i != index && DateKey.dateOnly(entry.item.start) == day)
          TrackBlock(
            minuteOf(entry.item.start),
            minuteOf(entry.item.end),
            TrackBlockKind.moved,
          ),
      if (choice != null)
        TrackBlock(
          minuteOf(choice!),
          minuteOf(choice!) + items[index].item.plannedMinutes,
          TrackBlockKind.choice,
        ),
    ];
    String label(int m) => _time.format(day.add(Duration(minutes: m)));
    return ExcludeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${DateFormat('EEEE').format(day)}, ${label(from)} – ${label(to)}',
            style: TendraText.bodyS.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: TendraSpace.s8),
          SizedBox(
            height: 26,
            child: CustomPaint(
              painter: DayTrackPainter(from: from, to: to, blocks: blocks),
            ),
          ),
          const SizedBox(height: TendraSpace.s4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label(from), style: TendraText.caption),
              Text(label(to), style: TendraText.caption),
            ],
          ),
          const SizedBox(height: TendraSpace.s4),
          Wrap(
            spacing: TendraSpace.s12,
            children: [
              _key(TendraColors.forest, null, 'Moved here'),
              _key(
                TendraColors.forest.withValues(alpha: 0.25),
                TendraColors.forest,
                'This session',
              ),
              _key(
                TendraColors.mint,
                TendraColors.forestLight,
                'Already planned',
              ),
            ],
          ),
        ],
      ),
    );
  }

  static Widget _key(Color fill, Color? border, String label) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(3),
          border: border == null ? null : Border.all(color: border),
        ),
      ),
      const SizedBox(width: 5),
      Text(label, style: TendraText.caption),
    ],
  );
}

/// Work that can't fit yet: its own dashed state (A1).
class _WaitingCard extends StatelessWidget {
  const _WaitingCard({required this.data, required this.unfit});

  final RecoveryData data;
  final RecoveryUnfit unfit;

  @override
  Widget build(BuildContext context) {
    final topic = data.topicName(unfit.topicId);
    final exam = data.examTitle(unfit.examId);
    final examDate = data.examDates[unfit.examId];
    final when = examDate == null ? '' : ' on ${_dayLong.format(examDate)}';
    return Semantics(
      container: true,
      child: CustomPaint(
        painter: const DashedBorderPainter(),
        child: Padding(
          padding: const EdgeInsets.all(TendraSpace.s16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Can\'t fit yet',
                style: TendraText.caption.copyWith(
                  color: TendraColors.bark,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: TendraSpace.s4),
              Text(
                '$topic, ${_minutes(unfit.unfinishedMinutes)}',
                style: TendraText.titleS,
              ),
              const SizedBox(height: TendraSpace.s4),
              Text(
                'There is no free study time left before $exam$when. It stays '
                'here, so nothing is lost.',
                style: TendraText.bodyS,
              ),
              TendraQuietButton(
                label: 'Add study time',
                onPressed: () => context.push(Routes.availability),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// A4: accepted

class _AcceptedView extends StatelessWidget {
  const _AcceptedView({required this.data, required this.proposal});

  final RecoveryData data;
  final RecoveryProposal proposal;

  @override
  Widget build(BuildContext context) {
    final items = [...proposal.items]
      ..sort((a, b) => a.item.start.compareTo(b.item.start));
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        TendraSpace.page,
        TendraSpace.s48,
        TendraSpace.page,
        TendraSpace.s32,
      ),
      children: [
        _WeekPath(data: data, plan: proposal.plan, settled: true),
        const SizedBox(height: TendraSpace.s16),
        const Text(
          'PLAN UPDATED',
          textAlign: TextAlign.center,
          style: TendraText.overline,
        ),
        const SizedBox(height: TendraSpace.s8),
        Semantics(
          header: true,
          liveRegion: true,
          child: Text(
            'Still growing, just a different way.',
            textAlign: TextAlign.center,
            style: TendraText.headline.copyWith(fontSize: 30, height: 1.15),
          ),
        ),
        const SizedBox(height: TendraSpace.s24),
        for (final entry in items)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 11),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: TendraColors.line)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    data.topicName(entry.item.topicId),
                    style: TendraText.label.copyWith(
                      color: TendraColors.forest,
                    ),
                  ),
                ),
                Text(
                  '${_day.format(entry.item.start)}, '
                  '${_time.format(entry.item.start)}',
                  style: TendraText.label.copyWith(
                    color: TendraColors.forest,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        for (final unfit in proposal.unfit)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 11),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: TendraColors.line)),
            ),
            child: Text(
              '${data.topicName(unfit.topicId)} still needs a time. It stays '
              'on Home.',
              style: TendraText.bodyS,
            ),
          ),
        const SizedBox(height: TendraSpace.s32),
        TendraPrimaryButton(
          label: 'See my week',
          onPressed: () => context.go(Routes.plan),
        ),
        const SizedBox(height: TendraSpace.s8),
        Center(
          child: TendraQuietButton(
            label: 'Back to Home',
            underline: false,
            onPressed: () => context.go(Routes.home),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Other states

class _Loading extends StatelessWidget {
  const _Loading({required this.error, required this.onBack});

  final String? error;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final message = error;
    return Padding(
      padding: const EdgeInsets.all(TendraSpace.page),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TendraPageHeader(
            overline: 'PLAN ADJUSTMENT',
            title: 'Find new times',
            onBack: onBack,
          ),
          const SizedBox(height: TendraSpace.s48),
          if (message == null) ...[
            const Center(child: CircularProgressIndicator()),
            const SizedBox(height: TendraSpace.s16),
            const Text(
              'Finding free times…',
              textAlign: TextAlign.center,
              style: TendraText.body,
            ),
          ] else
            FormErrorMessage(message: message),
        ],
      ),
    );
  }
}

class _NothingToMove extends StatelessWidget {
  const _NothingToMove({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(TendraSpace.page),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TendraPageHeader(
            overline: 'PLAN ADJUSTMENT',
            title: 'Nothing to move',
            subtitle:
                'No missed or partly done sessions are waiting for new times.',
            onBack: onBack,
          ),
        ],
      ),
    );
  }
}

class _NoLongerOpen extends StatelessWidget {
  const _NoLongerOpen({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(TendraSpace.page),
      child: TendraPageHeader(
        overline: 'PLAN ADJUSTMENT',
        title: 'This review is closed',
        subtitle: 'A newer plan or review replaced it. Your plan is unchanged.',
        onBack: onBack,
      ),
    );
  }
}
