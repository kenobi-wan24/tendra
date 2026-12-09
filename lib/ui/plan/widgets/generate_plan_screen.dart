import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:tendra/data/repositories/availability_repository.dart';
import 'package:tendra/domain/models/date_key.dart';
import 'package:tendra/domain/scheduling/plan_generator.dart';
import 'package:tendra/routing/routes.dart';
import 'package:tendra/ui/availability/widgets/availability_format.dart';
import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/themes/tendra_motion.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';
import 'package:tendra/ui/core/themes/tendra_tokens.dart';
import 'package:tendra/ui/core/ui/form_widgets.dart';
import 'package:tendra/ui/core/ui/session_row.dart';
import 'package:tendra/ui/core/ui/tendra_button.dart';
import 'package:tendra/ui/core/ui/tendra_page_header.dart';
import 'package:tendra/ui/core/ui/tendra_reveal.dart';
import 'package:tendra/ui/core/ui/tendra_status_mark.dart';
import 'package:tendra/ui/exams/view_models/exams_view_model.dart';
import 'package:tendra/ui/home/view_models/home_view_model.dart';
import 'package:tendra/ui/plan/view_models/generate_plan_view_model.dart';

/// Generate plan (PD-001, M17), in two steps on one screen:
///
/// 1. Choose: all upcoming exams (the default) or one exam.
/// 2. Review: what the plan contains, what it replaces, and anything that
///    does not fit. "Save this plan" is the only way anything is saved.
class GeneratePlanScreen extends ConsumerStatefulWidget {
  const GeneratePlanScreen({super.key});

  @override
  ConsumerState<GeneratePlanScreen> createState() => _GeneratePlanScreenState();
}

class _GeneratePlanScreenState extends ConsumerState<GeneratePlanScreen>
    with SingleTickerProviderStateMixin {
  late final _entrance = AnimationController(
    vsync: this,
    duration: TendraMotion.authEntrance,
  );
  var _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) _started = startEntrance(context, _entrance);
  }

  @override
  void dispose() {
    _entrance.dispose();
    super.dispose();
  }

  GeneratePlanViewModel get _viewModel =>
      ref.read(generatePlanViewModelProvider.notifier);

  void _leave() => context.canPop() ? context.pop() : context.go(Routes.home);

  /// Moving between the two steps replays the entrance.
  void _replay() {
    if (TendraMotion.reduced(context)) return;
    _entrance.forward(from: 0);
  }

  Future<void> _create() async {
    await _viewModel.createPlan();
    if (mounted && ref.read(generatePlanViewModelProvider).isReviewing) {
      _replay();
    }
  }

  Future<void> _save() async {
    final outcome = await _viewModel.savePlan();
    if (outcome == null || !mounted) return;
    showTendraSnackBar(
      context,
      outcome.queuedOffline
          ? 'Plan saved on this phone. It will sync when you\'re back online.'
          : 'Your study plan is saved.',
    );
    _leave();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(generatePlanViewModelProvider);
    final proposal = state.proposal;

    return PopScope(
      // Back from the review returns to choosing; nothing was saved.
      canPop: proposal == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _viewModel.backToChoosing();
          _replay();
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              TendraSpace.page,
              TendraSpace.s16,
              TendraSpace.page,
              TendraSpace.s24,
            ),
            child: proposal == null
                ? _ChooseStep(
                    state: state,
                    entrance: _entrance,
                    onBack: _leave,
                    onChoose: _viewModel.chooseScope,
                    onCreate: _create,
                  )
                : _ReviewStep(
                    state: state,
                    proposal: proposal,
                    entrance: _entrance,
                    onBack: () {
                      _viewModel.backToChoosing();
                      _replay();
                    },
                    onSave: _save,
                  ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Step 1: choose the exams
// ---------------------------------------------------------------------------

class _ChooseStep extends ConsumerWidget {
  const _ChooseStep({
    required this.state,
    required this.entrance,
    required this.onBack,
    required this.onChoose,
    required this.onCreate,
  });

  final GeneratePlanState state;
  final Animation<double> entrance;
  final VoidCallback onBack;
  final ValueChanged<String> onChoose;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final upcoming = [
      for (final item in ref.watch(examsViewModelProvider).value ?? const [])
        if (item.daysLeft >= 1) item,
    ];
    final weekly = ref.watch(weeklyAvailabilityProvider).value;
    final error = state.errorMessage;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TendraReveal(
          animation: entrance,
          end: 0.55,
          child: TendraPageHeader(
            overline: 'STUDY PLAN',
            title: 'Shape your',
            titleAccent: 'plan',
            subtitle:
                'Tendra fits your topics into your study times, always '
                'before each exam date. You review it before anything is '
                'saved.',
            onBack: onBack,
          ),
        ),
        const SizedBox(height: TendraSpace.s24),
        TendraReveal(
          animation: entrance,
          begin: 0.15,
          end: 0.75,
          offset: const Offset(0, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('WHICH EXAMS', style: TendraText.overline),
              const SizedBox(height: TendraSpace.s8),
              if (upcoming.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: TendraSpace.s12),
                  child: Text(
                    'There is no upcoming exam yet. Add an exam and its '
                    'topics first.',
                    style: TendraText.body,
                  ),
                )
              else ...[
                _ScopeOption(
                  title: 'All upcoming exams',
                  detail:
                      '${upcoming.length} '
                      '${upcoming.length == 1 ? 'exam' : 'exams'}, the first '
                      'on ${formatLongDate(upcoming.first.exam.examDate)}.',
                  selected: state.scope == allExamsScope,
                  onTap: () => onChoose(allExamsScope),
                ),
                for (final item in upcoming)
                  _ScopeOption(
                    title: item.exam.title,
                    detail:
                        '${formatLongDate(item.exam.examDate)}, in '
                        '${item.daysLeft} '
                        '${item.daysLeft == 1 ? 'day' : 'days'}.',
                    selected: state.scope == item.exam.id,
                    onTap: () => onChoose(item.exam.id),
                  ),
              ],
              const SizedBox(height: TendraSpace.s24),
              const Text('STUDY TIMES', style: TendraText.overline),
              const SizedBox(height: TendraSpace.s8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      weekly == null || !weekly.hasAnyTime
                          ? 'Not set yet. Tendra needs them to place sessions.'
                          : '${formatStudyTime(weekly.weeklyMinutes)} a week, '
                                'across ${weekly.studyDays} '
                                '${weekly.studyDays == 1 ? 'day' : 'days'}.',
                      style: TendraText.bodyS,
                    ),
                  ),
                  TextButton(
                    onPressed: () => context.push(Routes.availability),
                    style: TextButton.styleFrom(
                      foregroundColor: TendraColors.forest,
                      minimumSize: const Size(
                        TendraSize.minTouch,
                        TendraSize.minTouch,
                      ),
                      textStyle: TendraText.label,
                    ),
                    child: const Text('Change'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: TendraSpace.s32),
        if (error != null) FormErrorMessage(message: error),
        TendraPrimaryButton(
          label: 'Create my plan',
          icon: Icons.arrow_forward,
          loadingLabel: 'Creating',
          isLoading: state.isWorking,
          onPressed: upcoming.isEmpty ? null : onCreate,
        ),
        const SizedBox(height: TendraSpace.s8),
        const Text(
          'Finished study sessions always stay as they are.',
          textAlign: TextAlign.center,
          style: TendraText.caption,
        ),
      ],
    );
  }
}

/// One choice on a hairline, with a radio mark and words.
class _ScopeOption extends StatelessWidget {
  const _ScopeOption({
    required this.title,
    required this.detail,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String detail;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      button: true,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 60),
          padding: const EdgeInsets.symmetric(vertical: TendraSpace.s12),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: TendraColors.line)),
          ),
          child: Row(
            children: [
              Icon(
                selected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                color: selected ? TendraColors.forest : TendraColors.muted,
              ),
              const SizedBox(width: TendraSpace.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: TendraText.titleS),
                    const SizedBox(height: 2),
                    Text(detail, style: TendraText.bodyS),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Step 2: review the plan
// ---------------------------------------------------------------------------

class _ReviewStep extends StatelessWidget {
  const _ReviewStep({
    required this.state,
    required this.proposal,
    required this.entrance,
    required this.onBack,
    required this.onSave,
  });

  final GeneratePlanState state;
  final PlanProposal proposal;
  final Animation<double> entrance;
  final VoidCallback onBack;
  final VoidCallback onSave;

  /// Days shown in the preview; the rest is summarised in words.
  static const _previewDays = 3;

  @override
  Widget build(BuildContext context) {
    final result = proposal.result;
    final sessions = result.sessions;
    final error = state.errorMessage;

    final byDay = <DateTime, List<PlannedSession>>{};
    for (final session in sessions) {
      byDay.putIfAbsent(DateKey.dateOnly(session.start), () => []).add(session);
    }
    final previewDays = byDay.keys.take(_previewDays).toList();
    final previewCount = previewDays.fold(
      0,
      (sum, d) => sum + byDay[d]!.length,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TendraReveal(
          animation: entrance,
          end: 0.55,
          child: TendraPageHeader(
            overline: 'YOUR NEW PLAN',
            title: 'Here\'s your',
            titleAccent: 'plan',
            subtitle: sessions.isEmpty
                ? 'No session fits in your study times before the exam date.'
                : _summary(sessions),
            onBack: onBack,
          ),
        ),
        const SizedBox(height: TendraSpace.s24),
        TendraReveal(
          animation: entrance,
          begin: 0.15,
          end: 0.75,
          offset: const Offset(0, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (proposal.replaced.isNotEmpty) ...[
                _Note(
                  icon: Icons.swap_horiz,
                  text:
                      'This replaces ${proposal.replaced.length} upcoming '
                      '${proposal.replaced.length == 1 ? 'session' : 'sessions'} '
                      'from your current plan. Finished sessions stay as '
                      'they are.',
                ),
                const SizedBox(height: TendraSpace.s16),
              ],
              if (!result.fitsAll) ...[
                _DoesNotFit(proposal: proposal),
                const SizedBox(height: TendraSpace.s24),
              ],
              for (final examId in proposal.examTitles.keys)
                if (sessions.any((s) => s.examId == examId) ||
                    result.unfit.any((u) => u.examId == examId))
                  _ExamSummary(
                    title: proposal.examTitles[examId]!,
                    sessions: [
                      for (final s in sessions)
                        if (s.examId == examId) s,
                    ],
                  ),
              if (previewDays.isNotEmpty) ...[
                const SizedBox(height: TendraSpace.s24),
                const Text('THE FIRST DAYS', style: TendraText.overline),
                for (final day in previewDays) ...[
                  const SizedBox(height: TendraSpace.s12),
                  Text(formatLongDate(day), style: TendraText.label),
                  const SizedBox(height: TendraSpace.s4),
                  for (final session in byDay[day]!)
                    SessionRow(
                      time: formatClock(
                        session.start.hour * 60 + session.start.minute,
                      ),
                      duration: '${session.minutes} min',
                      topic: proposal.topicNames[session.topicId] ?? 'Topic',
                      exam: proposal.examTitles[session.examId] ?? 'Exam',
                      status: TendraStatus.planned,
                    ),
                ],
                if (sessions.length > previewCount) ...[
                  const SizedBox(height: TendraSpace.s8),
                  Text(
                    'And ${sessions.length - previewCount} more '
                    '${sessions.length - previewCount == 1 ? 'session' : 'sessions'} '
                    'after that.',
                    style: TendraText.caption,
                  ),
                ],
              ],
            ],
          ),
        ),
        const SizedBox(height: TendraSpace.s32),
        if (error != null) FormErrorMessage(message: error),
        TendraPrimaryButton(
          label: 'Save this plan',
          loadingLabel: 'Saving',
          isLoading: state.isWorking,
          onPressed: sessions.isEmpty ? null : onSave,
        ),
        const SizedBox(height: TendraSpace.s8),
        Center(
          child: TendraQuietButton(
            label: 'Change exams',
            onPressed: state.isWorking ? null : onBack,
          ),
        ),
      ],
    );
  }

  /// "12 sessions, 6 h of study, from Friday, 4 December to Tuesday,
  /// 8 December."
  static String _summary(List<PlannedSession> sessions) {
    final minutes = sessions.fold(0, (sum, s) => sum + s.minutes);
    final count = sessions.length;
    final first = formatLongDate(sessions.first.start);
    final last = formatLongDate(sessions.last.start);
    final when = first == last ? 'on $first' : 'from $first to $last';
    return '$count ${count == 1 ? 'session' : 'sessions'}, '
        '${formatStudyTime(minutes)} of study, $when.';
  }
}

/// One exam's share of the plan, on a hairline.
class _ExamSummary extends StatelessWidget {
  const _ExamSummary({required this.title, required this.sessions});

  final String title;
  final List<PlannedSession> sessions;

  @override
  Widget build(BuildContext context) {
    final minutes = sessions.fold(0, (sum, s) => sum + s.minutes);
    final detail = sessions.isEmpty
        ? 'No sessions fit before this exam.'
        : '${sessions.length} '
              '${sessions.length == 1 ? 'session' : 'sessions'}, '
              '${formatStudyTime(minutes)}. The last one is on '
              '${DateFormat('EEEE, d MMMM').format(sessions.last.start)}.';
    return Container(
      padding: const EdgeInsets.symmetric(vertical: TendraSpace.s12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: TendraColors.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TendraText.titleS),
          const SizedBox(height: 2),
          Text(detail, style: TendraText.bodyS),
        ],
      ),
    );
  }
}

/// The "can't fit" warning (CLAUDE.md §3): what did not fit, and what the
/// student can do. Sunlight marks it as needing them.
class _DoesNotFit extends StatelessWidget {
  const _DoesNotFit({required this.proposal});

  final PlanProposal proposal;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(TendraSpace.s16),
        decoration: BoxDecoration(
          color: TendraColors.sunlightSoft,
          borderRadius: BorderRadius.circular(TendraRadius.card),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: TendraColors.forest),
                SizedBox(width: TendraSpace.s8),
                Expanded(
                  child: Text(
                    'Some study time doesn\'t fit',
                    style: TendraText.titleS,
                  ),
                ),
              ],
            ),
            const SizedBox(height: TendraSpace.s8),
            for (final item in proposal.result.unfit)
              Padding(
                padding: const EdgeInsets.only(bottom: TendraSpace.s4),
                child: Text(
                  '${proposal.topicNames[item.topicId] ?? 'A topic'}, for '
                  '${proposal.examTitles[item.examId] ?? 'an exam'}: '
                  '${formatStudyTime(item.minutes)} left over.',
                  style: TendraText.bodyS,
                ),
              ),
            const SizedBox(height: TendraSpace.s4),
            const Text(
              'Add more study times or date changes, then create the plan '
              'again. You can still save this plan; nothing is removed '
              'from your topics.',
              style: TendraText.bodyS,
            ),
          ],
        ),
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: TendraColors.forestLight),
        const SizedBox(width: TendraSpace.s8),
        Expanded(child: Text(text, style: TendraText.bodyS)),
      ],
    );
  }
}
