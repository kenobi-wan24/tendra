import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tendra/data/repositories/preferences_repository.dart';
import 'package:tendra/domain/models/study_session.dart';
import 'package:tendra/domain/scheduling/study_progress.dart';
import 'package:tendra/routing/routes.dart';
import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';
import 'package:tendra/ui/core/themes/tendra_tokens.dart';
import 'package:tendra/ui/core/ui/focus_ring.dart';
import 'package:tendra/ui/core/ui/form_widgets.dart';
import 'package:tendra/ui/core/ui/tendra_button.dart';
import 'package:tendra/ui/core/ui/tendra_page_header.dart';
import 'package:tendra/ui/plan/view_models/schedule_view_model.dart';
import 'package:tendra/ui/session/view_models/focus_session_view_model.dart';
import 'package:tendra/utils/clock.dart';

/// Focus session (SES-01, M8), redesigned 10 Dec 2026 (owner request:
/// "less is more, simple and calming"): a forest screen with one ring.
///
///   (<)  Cells                               (timer settings)
///        Biology Unit Test
///
///            ╭───────────╮
///            │   24:31   │   the ring fills with focused time (sage)
///            │ left of 30│   the words inside say the state
///            ╰───────────╯
///                ( ❚❚ )
///                Pause
///
///      End early                     Finish
///
/// "When the planned time is up" moved behind the settings button.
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

    final timing = item != null && state.summary == null;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: timing ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: timing ? TendraColors.forest : TendraColors.ivory,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                timing ? TendraSpace.s12 : TendraSpace.page,
                timing ? TendraSpace.s8 : TendraSpace.s16,
                timing ? TendraSpace.s12 : TendraSpace.page,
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
                      // Fills the screen so the controls sit low and calm;
                      // still scrolls with large system text.
                      minHeight:
                          box.maxHeight - TendraSpace.s8 - TendraSpace.s24,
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
    required this.minHeight,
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

  final double minHeight;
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
    } else if (!running) {
      clock = _clock(focused);
      words = item.statusText;
    } else if (over) {
      clock = '+${_clock(focused - planned)}';
      words = 'over your planned ${session.plannedMinutes} minutes';
    } else {
      clock = _clock(planned - focused);
      words = session.isPaused
          ? 'Paused. ${_clock(planned - focused)} left.'
          : 'left of ${session.plannedMinutes} minutes';
    }

    final muted = TendraText.bodyS.copyWith(color: TendraColors.onDarkMuted);
    final ringSize = (MediaQuery.sizeOf(context).width * 0.68).clamp(
      200.0,
      280.0,
    );

    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: minHeight),
      child: IntrinsicHeight(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _DarkHeader(
              item: item,
              onBack: onBack,
              onSettings: () => _showTimerSettings(context, mode, onMode),
            ),
            const Spacer(),
            Center(
              child: Semantics(
                label: '$clock, $words',
                excludeSemantics: true,
                child: FocusRing(
                  progress: planned == 0 ? 0 : focused / planned,
                  size: ringSize,
                  stroke: 10,
                  showHead: !notStarted,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        clock,
                        style: TendraText.numeralXL.copyWith(
                          color: TendraColors.onDark,
                          fontSize: 60,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: TendraSpace.s8),
                      SizedBox(
                        width: ringSize * 0.66,
                        child: Text(
                          words,
                          textAlign: TextAlign.center,
                          style: muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: TendraSpace.s32),
            if (error != null)
              Container(
                margin: const EdgeInsets.only(bottom: TendraSpace.s12),
                padding: const EdgeInsets.all(TendraSpace.s12),
                decoration: BoxDecoration(
                  color: TendraColors.onDark,
                  borderRadius: BorderRadius.circular(TendraRadius.input),
                ),
                child: FormErrorMessage(message: error),
              ),
            if (timeUp)
              _TimeUpPanel(
                minutes: session.plannedMinutes,
                isWorking: state.isWorking,
                onFinish: onFinish,
                onKeepGoing: onKeepGoing,
              )
            else if (notStarted) ...[
              _RoundControl(
                icon: Icons.play_arrow_rounded,
                label: 'Start focus',
                isLoading: state.isWorking,
                onPressed: item.canStart ? onStart : null,
              ),
              if (!item.canStart) ...[
                const SizedBox(height: TendraSpace.s8),
                Text(
                  'You can start this session on its day.',
                  textAlign: TextAlign.center,
                  style: muted,
                ),
              ],
            ] else if (running)
              _RoundControl(
                icon: session.isPaused
                    ? Icons.play_arrow_rounded
                    : Icons.pause_rounded,
                label: session.isPaused ? 'Resume' : 'Pause',
                onPressed: state.isWorking
                    ? null
                    : (session.isPaused ? onResume : onPause),
              ),
            const Spacer(),
            if (running && !timeUp)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _QuietLight(
                    label: 'End early',
                    onPressed: state.isWorking ? null : onEndEarly,
                  ),
                  _QuietLight(
                    label: 'Finish',
                    icon: Icons.check_rounded,
                    strong: true,
                    onPressed: state.isWorking ? null : onFinish,
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

/// Timer settings: what happens when the planned time is up.
Future<void> _showTimerSettings(
  BuildContext context,
  TimerMode mode,
  ValueChanged<TimerMode> onMode,
) {
  return showModalBottomSheet<void>(
    context: context,
    builder: (sheetContext) {
      Widget option(String title, String body, TimerMode value) {
        final selected = mode == value;
        return ListTile(
          contentPadding: EdgeInsets.zero,
          minTileHeight: TendraSize.minTouch,
          leading: Icon(
            selected
                ? Icons.radio_button_checked_rounded
                : Icons.radio_button_off_rounded,
            color: TendraColors.forest,
          ),
          title: Text(title, style: TendraText.titleS),
          subtitle: Text(body, style: TendraText.caption),
          selected: selected,
          onTap: () {
            onMode(value);
            Navigator.pop(sheetContext);
          },
        );
      }

      return SafeArea(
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
              const Text(
                'When the planned time is up',
                style: TendraText.section,
              ),
              const SizedBox(height: TendraSpace.s8),
              option(
                'Stop and ask me',
                'The timer pauses so you can finish or keep going.',
                TimerMode.stopAtPlanned,
              ),
              option(
                'Keep going',
                'The timer counts on until you finish.',
                TimerMode.keepGoing,
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// Back, the topic and its exam, and the timer settings button.
class _DarkHeader extends StatelessWidget {
  const _DarkHeader({
    required this.item,
    required this.onBack,
    required this.onSettings,
  });

  final ScheduleItem item;
  final VoidCallback onBack;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          tooltip: 'Back',
          onPressed: onBack,
          color: TendraColors.onDark,
          icon: const Icon(Icons.chevron_left),
        ),
        const SizedBox(width: TendraSpace.s4),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  item.topicName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TendraText.titleS.copyWith(color: TendraColors.onDark),
                ),
              ),
              Text(
                item.examTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TendraText.caption.copyWith(
                  color: TendraColors.onDarkMuted,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Timer settings',
          onPressed: onSettings,
          color: TendraColors.onDarkMuted,
          icon: const Icon(Icons.tune_rounded),
        ),
      ],
    );
  }
}

/// A quiet text button on forest.
class _QuietLight extends StatelessWidget {
  const _QuietLight({
    required this.label,
    required this.onPressed,
    this.icon,
    this.strong = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final color = strong ? TendraColors.onDark : TendraColors.onDarkMuted;
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: color,
        minimumSize: const Size(TendraSize.minTouch, TendraSize.minTouch),
        padding: const EdgeInsets.symmetric(horizontal: TendraSpace.s12),
        textStyle: TendraText.button.copyWith(
          fontWeight: strong ? FontWeight.w700 : FontWeight.w600,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 18), const SizedBox(width: 6)],
          Text(label),
        ],
      ),
    );
  }
}

/// The round play / pause button with its word under it. The word is
/// part of the button, so tapping either works.
class _RoundControl extends StatelessWidget {
  const _RoundControl({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !isLoading;
    return Center(
      child: Semantics(
        button: true,
        enabled: enabled,
        label: label,
        excludeSemantics: true,
        child: InkWell(
          onTap: enabled ? onPressed : null,
          customBorder: const CircleBorder(),
          child: Padding(
            padding: const EdgeInsets.all(TendraSpace.s8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: enabled || isLoading
                        ? TendraColors.onDark
                        : TendraColors.onDarkTrack,
                  ),
                  child: isLoading
                      ? const Padding(
                          padding: EdgeInsets.all(23),
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            color: TendraColors.forest,
                          ),
                        )
                      : Icon(
                          icon,
                          size: 32,
                          color: enabled
                              ? TendraColors.forest
                              : TendraColors.onDarkMuted,
                        ),
                ),
                const SizedBox(height: TendraSpace.s8),
                Text(
                  label,
                  style: TendraText.label.copyWith(
                    color: TendraColors.onDarkMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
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
          color: TendraColors.onDark,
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
