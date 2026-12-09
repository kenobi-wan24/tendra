import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tendra/data/repositories/preferences_repository.dart';
import 'package:tendra/domain/models/study_session.dart';
import 'package:tendra/domain/scheduling/study_progress.dart';
import 'package:tendra/routing/routes.dart';
import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';
import 'package:tendra/ui/core/themes/tendra_tokens.dart';
import 'package:tendra/ui/core/ui/form_widgets.dart';
import 'package:tendra/ui/core/ui/tendra_button.dart';
import 'package:tendra/ui/core/ui/tendra_page_header.dart';
import 'package:tendra/ui/plan/view_models/schedule_view_model.dart';
import 'package:tendra/ui/plan/widgets/schedule_widgets.dart';
import 'package:tendra/ui/session/view_models/focus_session_view_model.dart';
import 'package:tendra/utils/clock.dart';

/// Focus session (SES-01, M8).
///
///   FOCUS SESSION
///   *Cells*
///   For Biology Unit Test. Planned 4:00–4:30 PM.
///            24:31
///      left of 30 minutes
///   [=========-----]     focused time (sage: growth)
///   WHEN THE PLANNED TIME IS UP  (Stop and ask) (Keep going)
///   [ Pause ]  [ Finish ]  End early
///
/// The clock counts only focused time: pauses never count. Finish saves the
/// session as done, End early as partly done; both keep the actual focused
/// minutes separate from the planned ones.
class FocusSessionScreen extends ConsumerStatefulWidget {
  const FocusSessionScreen({super.key, required this.sessionId});

  final String sessionId;

  @override
  ConsumerState<FocusSessionScreen> createState() => _FocusSessionScreenState();
}

class _FocusSessionScreenState extends ConsumerState<FocusSessionScreen> {
  Timer? _ticker;

  FocusSessionViewModel get _viewModel =>
      ref.read(focusSessionViewModelProvider(widget.sessionId).notifier);

  @override
  void initState() {
    super.initState();
    // Opening a running session here is not an interruption.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _viewModel.markOpenedInThisRun();
    });
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  void _tick() {
    if (!mounted) return;
    final mode = ref.read(timerModeProvider).value ?? TimerMode.stopAtPlanned;
    _viewModel.pauseIfTimeIsUp(mode);
    setState(() {}); // redraw the clock
  }

  void _leave() => context.canPop() ? context.pop() : context.go(Routes.home);

  Future<void> _confirmEndEarly(int focusedMinutes) async {
    final end = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: TendraColors.surface,
        title: const Text('End early?', style: TendraText.section),
        content: Text(
          '$focusedMinutes focused '
          '${focusedMinutes == 1 ? 'minute' : 'minutes'} will be saved as '
          'partly done. What is left stays in your topic for the next plan.',
          style: TendraText.body,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Keep studying'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('End early'),
          ),
        ],
      ),
    );
    if (end ?? false) await _viewModel.end(completed: false);
  }

  @override
  Widget build(BuildContext context) {
    final schedule = ref.watch(scheduleProvider);
    final state = ref.watch(focusSessionViewModelProvider(widget.sessionId));
    final mode = ref.watch(timerModeProvider).value ?? TimerMode.stopAtPlanned;
    final now = ref.watch(clockProvider)();
    final item = schedule.items
        .where((i) => i.session.id == widget.sessionId)
        .firstOrNull;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            TendraSpace.page,
            TendraSpace.s16,
            TendraSpace.page,
            TendraSpace.s24,
          ),
          child: item == null
              ? TendraPageHeader(
                  overline: 'FOCUS SESSION',
                  title: 'Session not',
                  titleAccent: 'found',
                  subtitle:
                      'It may have been replaced by a newer plan. Open your '
                      'plan to pick another session.',
                  onBack: _leave,
                )
              : state.summary != null
              ? _SavedView(
                  item: item,
                  state: state,
                  onMarkComplete: _viewModel.markTopicComplete,
                  onDone: _leave,
                )
              : _TimerView(
                  item: item,
                  state: state,
                  mode: mode,
                  now: now,
                  onBack: _leave,
                  onStart: _viewModel.start,
                  onPause: _viewModel.pause,
                  onResume: _viewModel.resume,
                  onKeepGoing: _viewModel.keepGoing,
                  onFinish: () => _viewModel.end(completed: true),
                  onEndEarly: () => _confirmEndEarly(
                    item.session.focusedSecondsAt(now) ~/ 60,
                  ),
                  onMode: _viewModel.setTimerMode,
                ),
        ),
      ),
    );
  }
}

/// mm:ss
String _clock(int seconds) {
  final m = (seconds ~/ 60).toString().padLeft(2, '0');
  final s = (seconds % 60).toString().padLeft(2, '0');
  return '$m:$s';
}

class _TimerView extends StatelessWidget {
  const _TimerView({
    required this.item,
    required this.state,
    required this.mode,
    required this.now,
    required this.onBack,
    required this.onStart,
    required this.onPause,
    required this.onResume,
    required this.onKeepGoing,
    required this.onFinish,
    required this.onEndEarly,
    required this.onMode,
  });

  final ScheduleItem item;
  final FocusSessionState state;
  final TimerMode mode;
  final DateTime now;
  final VoidCallback onBack;
  final VoidCallback onStart;
  final VoidCallback onPause;
  final VoidCallback onResume;
  final VoidCallback onKeepGoing;
  final VoidCallback onFinish;
  final VoidCallback onEndEarly;
  final ValueChanged<TimerMode> onMode;

  @override
  Widget build(BuildContext context) {
    final session = item.session;
    final planned = session.plannedMinutes * 60;
    final focused = session.focusedSecondsAt(now);
    final notStarted = session.status == SessionStatus.planned;
    final running = session.status == SessionStatus.inProgress;
    final over = focused > planned;
    final timeUp =
        running &&
        session.isPaused &&
        focused >= planned &&
        mode == TimerMode.stopAtPlanned &&
        !state.keepGoingThisTime;
    final error = state.errorMessage;

    final String clock;
    final String words;
    if (notStarted) {
      clock = _clock(planned);
      words = '${session.plannedMinutes} minutes planned';
    } else if (over) {
      clock = '+${_clock(focused - planned)}';
      words = 'over your planned ${session.plannedMinutes} minutes';
    } else {
      clock = _clock(planned - focused);
      words = session.isPaused
          ? 'Paused. ${_clock(planned - focused)} left.'
          : 'left of ${session.plannedMinutes} minutes';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TendraPageHeader(
          overline: 'FOCUS SESSION',
          title: item.topicName,
          subtitle: 'For ${item.examTitle}. Planned ${sessionTimeRange(item)}.',
          onBack: onBack,
        ),
        const SizedBox(height: TendraSpace.s32),
        Semantics(
          liveRegion: false,
          label: '$clock, $words',
          excludeSemantics: true,
          child: Column(
            children: [
              Text(
                clock,
                textAlign: TextAlign.center,
                style: TendraText.numeralXL.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: TendraSpace.s8),
              Text(words, textAlign: TextAlign.center, style: TendraText.body),
            ],
          ),
        ),
        const SizedBox(height: TendraSpace.s16),
        // Focused time as a growing line (sage: growth only).
        ExcludeSemantics(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: SizedBox(
              height: 6,
              child: ColoredBox(
                color: TendraColors.line,
                child: FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: planned == 0
                      ? 0
                      : (focused / planned).clamp(0.0, 1.0),
                  child: const ColoredBox(color: TendraColors.sage),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: TendraSpace.s8),
        Text(
          '${focused ~/ 60} focused '
          '${focused ~/ 60 == 1 ? 'minute' : 'minutes'} so far.',
          textAlign: TextAlign.center,
          style: TendraText.caption,
        ),
        const SizedBox(height: TendraSpace.s24),
        const Text('WHEN THE PLANNED TIME IS UP', style: TendraText.overline),
        const SizedBox(height: TendraSpace.s8),
        Wrap(
          spacing: TendraSpace.s8,
          children: [
            ChoiceChip(
              label: const Text('Stop and ask me'),
              selected: mode == TimerMode.stopAtPlanned,
              onSelected: (_) => onMode(TimerMode.stopAtPlanned),
            ),
            ChoiceChip(
              label: const Text('Keep going'),
              selected: mode == TimerMode.keepGoing,
              onSelected: (_) => onMode(TimerMode.keepGoing),
            ),
          ],
        ),
        const SizedBox(height: TendraSpace.s32),
        if (error != null) FormErrorMessage(message: error),
        if (timeUp)
          _TimeUpPanel(
            minutes: session.plannedMinutes,
            isWorking: state.isWorking,
            onFinish: onFinish,
            onKeepGoing: onKeepGoing,
          )
        else if (notStarted) ...[
          TendraPrimaryButton(
            label: 'Start focus',
            icon: Icons.play_arrow_rounded,
            isLoading: state.isWorking,
            onPressed: item.canStart ? onStart : null,
          ),
          if (!item.canStart) ...[
            const SizedBox(height: TendraSpace.s8),
            const Text(
              'You can start this session on its day.',
              textAlign: TextAlign.center,
              style: TendraText.caption,
            ),
          ],
        ] else if (running) ...[
          TendraPrimaryButton(
            label: session.isPaused ? 'Resume' : 'Pause',
            icon: session.isPaused
                ? Icons.play_arrow_rounded
                : Icons.pause_rounded,
            onPressed: state.isWorking
                ? null
                : (session.isPaused ? onResume : onPause),
          ),
          const SizedBox(height: TendraSpace.s12),
          TendraSecondaryButton(
            label: 'Finish',
            onPressed: state.isWorking ? null : onFinish,
          ),
          const SizedBox(height: TendraSpace.s8),
          Center(
            child: TendraQuietButton(
              label: 'End early',
              onPressed: state.isWorking ? null : onEndEarly,
            ),
          ),
        ] else
          Text(
            item.statusText,
            textAlign: TextAlign.center,
            style: TendraText.body,
          ),
      ],
    );
  }
}

/// "Stop and ask": the planned time is up. Finish, or keep going.
class _TimeUpPanel extends StatelessWidget {
  const _TimeUpPanel({
    required this.minutes,
    required this.isWorking,
    required this.onFinish,
    required this.onKeepGoing,
  });

  final int minutes;
  final bool isWorking;
  final VoidCallback onFinish;
  final VoidCallback onKeepGoing;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(TendraSpace.s16),
        decoration: BoxDecoration(
          color: TendraColors.mint,
          borderRadius: BorderRadius.circular(TendraRadius.card),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Your planned $minutes minutes are up',
              style: TendraText.titleS,
            ),
            const SizedBox(height: TendraSpace.s4),
            const Text(
              'The timer is paused. Finish to save this session, or keep '
              'going if you want more time.',
              style: TendraText.bodyS,
            ),
            const SizedBox(height: TendraSpace.s16),
            TendraPrimaryButton(
              label: 'Finish',
              isLoading: isWorking,
              onPressed: onFinish,
            ),
            const SizedBox(height: TendraSpace.s8),
            Center(
              child: TendraQuietButton(
                label: 'Keep going',
                onPressed: isWorking ? null : onKeepGoing,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// What this session did for the exam's tree, in one plain sentence (M23).
String _leafSentence(SessionSummary summary, String examTitle) {
  final total = summary.leavesTotal;
  final now = '$total ${total == 1 ? 'leaf' : 'leaves'}';
  if (summary.grewLeaf) return 'Your $examTitle tree grew a leaf. It has $now.';
  if (!summary.completed) {
    return 'Ending early grows no leaf, but these minutes still count.';
  }
  return 'Sessions of ${StudyProgress.minutesForLeaf} focused minutes or more '
      'grow a leaf. These minutes still count.';
}

/// After saving: the facts, and the offer to mark the topic complete.
class _SavedView extends StatelessWidget {
  const _SavedView({
    required this.item,
    required this.state,
    required this.onMarkComplete,
    required this.onDone,
  });

  final ScheduleItem item;
  final FocusSessionState state;
  final VoidCallback onMarkComplete;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final summary = state.summary!;
    final minutes = summary.focusedMinutes;
    final error = state.errorMessage;
    final offer = summary.reachedEstimate && !state.topicMarkedComplete;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TendraPageHeader(
          overline: summary.completed ? 'SESSION DONE' : 'SESSION PARTLY DONE',
          title: '$minutes focused',
          titleAccent: minutes == 1 ? 'minute' : 'minutes',
          subtitle: '${item.topicName}, for ${item.examTitle}.',
        ),
        const SizedBox(height: TendraSpace.s24),
        Text(_leafSentence(summary, item.examTitle), style: TendraText.body),
        if (!summary.completed) ...[
          const SizedBox(height: TendraSpace.s8),
          const Text(
            'What is left stays in this topic. A new plan includes it.',
            style: TendraText.bodyS,
          ),
        ],
        if (state.topicMarkedComplete) ...[
          const SizedBox(height: TendraSpace.s16),
          Text(
            '${item.topicName} is marked complete.',
            style: TendraText.titleS,
          ),
        ],
        const SizedBox(height: TendraSpace.s32),
        if (error != null) FormErrorMessage(message: error),
        if (offer) ...[
          Container(
            padding: const EdgeInsets.all(TendraSpace.s16),
            decoration: BoxDecoration(
              color: TendraColors.mint,
              borderRadius: BorderRadius.circular(TendraRadius.card),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'You have reached your estimate for ${item.topicName}',
                  style: TendraText.titleS,
                ),
                const SizedBox(height: TendraSpace.s4),
                const Text(
                  'Mark it complete if you feel done with it. Only you '
                  'decide; Tendra never marks a topic complete for you.',
                  style: TendraText.bodyS,
                ),
                const SizedBox(height: TendraSpace.s16),
                TendraPrimaryButton(
                  label: 'Mark ${item.topicName} complete',
                  isLoading: state.isWorking,
                  onPressed: onMarkComplete,
                ),
              ],
            ),
          ),
          const SizedBox(height: TendraSpace.s12),
          TendraSecondaryButton(label: 'Not yet', onPressed: onDone),
        ] else
          TendraPrimaryButton(label: 'Done', onPressed: onDone),
      ],
    );
  }
}
