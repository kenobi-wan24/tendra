import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tendra/domain/models/availability.dart';
import 'package:tendra/routing/routes.dart';
import 'package:tendra/ui/availability/view_models/availability_view_model.dart';
import 'package:tendra/ui/availability/widgets/availability_format.dart';
import 'package:tendra/ui/availability/widgets/date_change_sheet.dart';
import 'package:tendra/ui/availability/widgets/day_times_sheet.dart';
import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/themes/tendra_motion.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';
import 'package:tendra/ui/core/themes/tendra_tokens.dart';
import 'package:tendra/ui/core/ui/form_widgets.dart';
import 'package:tendra/ui/core/ui/load_error.dart';
import 'package:tendra/ui/core/ui/tendra_button.dart';
import 'package:tendra/ui/core/ui/tendra_page_header.dart';
import 'package:tendra/ui/core/ui/tendra_reveal.dart';
import 'package:tendra/ui/home/view_models/home_view_model.dart';

/// Study times (S17, extended for DEC-001 M15; design item O-7):
///
///   (back)
///   STUDY TIMES
///   When can you *study?*
///   8 h 30 min a week, across 4 days.
///   Monday     4:00 PM–6:00 PM            2 h  >
///   Tuesday    Not available                   >
///   ...
///   DATE CHANGES
///   Friday, 18 December    Day off            ×
///   [ Add a date change ]
///   [ Save study times ]
///
/// Every change stays a draft until "Save study times", which writes the
/// week and the date changes together in one batch.
class AvailabilityScreen extends ConsumerStatefulWidget {
  const AvailabilityScreen({super.key});

  @override
  ConsumerState<AvailabilityScreen> createState() => _AvailabilityScreenState();
}

class _AvailabilityScreenState extends ConsumerState<AvailabilityScreen>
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

  AvailabilityViewModel get _viewModel =>
      ref.read(availabilityViewModelProvider.notifier);

  Future<void> _editDay(AvailabilityDraft draft, int weekday) async {
    final result = await showDayTimesSheet(
      context,
      weekday: weekday,
      windows: draft.weekly.windowsOn(weekday),
    );
    if (result == null) return;
    _viewModel.setDay(weekday, result.windows, alsoOn: result.alsoOn);
  }

  Future<void> _editDateChange(
    AvailabilityDraft draft, [
    AvailabilityException? existing,
  ]) async {
    final change = await showDateChangeSheet(
      context,
      today: draft.today,
      weekly: draft.weekly,
      initial: existing,
    );
    if (change == null) return;
    // Editing to a different date moves the change: drop the old date.
    if (existing != null && existing.date != change.date) {
      _viewModel.removeException(existing.date);
    }
    _viewModel.putException(change);
  }

  Future<void> _save() async {
    final outcome = await _viewModel.save();
    if (outcome == null || !mounted) return;
    showTendraSnackBar(
      context,
      outcome.queuedOffline
          ? 'Saved on this phone. It will sync when you\'re back online.'
          : 'Study times saved.',
    );
    _leave();
  }

  void _leave() => context.canPop() ? context.pop() : context.go(Routes.home);

  /// Unsaved changes: ask before throwing them away.
  Future<void> _confirmLeave() async {
    final discard = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: TendraColors.surface,
        title: const Text('Leave without saving?', style: TendraText.section),
        content: const Text(
          'Your changes to your study times will be lost.',
          style: TendraText.body,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Keep editing'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(foregroundColor: TendraColors.error),
            child: const Text('Leave'),
          ),
        ],
      ),
    );
    if ((discard ?? false) && mounted) _leave();
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(availabilityViewModelProvider);
    final draft = async.value;
    final unsaved = draft != null && draft.hasChanges && !draft.isSaving;

    return PopScope(
      canPop: !unsaved,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmLeave();
      },
      child: Scaffold(
        body: SafeArea(
          child: async.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(TendraSpace.page),
                  child: TendraPageHeader(
                    overline: 'STUDY TIMES',
                    title: 'When can you',
                    titleAccent: 'study?',
                    onBack: _leave,
                  ),
                ),
                LoadError(
                  title: 'Your study times could not be loaded',
                  error: error,
                  onRetry: () => ref.invalidate(availabilityViewModelProvider),
                ),
              ],
            ),
            data: (draft) => _Content(
              draft: draft,
              entrance: _entrance,
              onBack: () => unsaved ? _confirmLeave() : _leave(),
              onEditDay: (weekday) => _editDay(draft, weekday),
              onAddDateChange: () => _editDateChange(draft),
              onEditDateChange: (change) => _editDateChange(draft, change),
              onRemoveDateChange: (change) =>
                  _viewModel.removeException(change.date),
              onSave: _save,
            ),
          ),
        ),
      ),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({
    required this.draft,
    required this.entrance,
    required this.onBack,
    required this.onEditDay,
    required this.onAddDateChange,
    required this.onEditDateChange,
    required this.onRemoveDateChange,
    required this.onSave,
  });

  final AvailabilityDraft draft;
  final Animation<double> entrance;
  final VoidCallback onBack;
  final ValueChanged<int> onEditDay;
  final VoidCallback onAddDateChange;
  final ValueChanged<AvailabilityException> onEditDateChange;
  final ValueChanged<AvailabilityException> onRemoveDateChange;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final weekly = draft.weekly;
    final dateChanges = draft.upcomingExceptions;
    final error = draft.errorMessage;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        TendraSpace.page,
        TendraSpace.s16,
        TendraSpace.page,
        TendraSpace.s24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TendraReveal(
            animation: entrance,
            end: 0.55,
            child: TendraPageHeader(
              overline: 'STUDY TIMES',
              title: 'When can you',
              titleAccent: 'study?',
              subtitle:
                  'Add the times you\'re usually free. Your plan only uses '
                  'these times and never goes past an exam date.',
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
                Text(
                  weekly.hasAnyTime
                      ? '${formatStudyTime(weekly.weeklyMinutes)} a week, '
                            'across ${weekly.studyDays} '
                            '${weekly.studyDays == 1 ? 'day' : 'days'}.'
                      : 'No study times yet. Tap a day to add one.',
                  style: TendraText.titleS,
                ),
                const SizedBox(height: TendraSpace.s8),
                for (
                  var weekday = DateTime.monday;
                  weekday <= DateTime.sunday;
                  weekday++
                )
                  _DayRow(
                    weekday: weekday,
                    windows: weekly.windowsOn(weekday),
                    minutes: weekly.minutesOn(weekday),
                    onTap: () => onEditDay(weekday),
                  ),
              ],
            ),
          ),
          const SizedBox(height: TendraSpace.s32),
          TendraReveal(
            animation: entrance,
            begin: 0.3,
            end: 0.9,
            offset: const Offset(0, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('DATE CHANGES', style: TendraText.overline),
                const SizedBox(height: TendraSpace.s4),
                const Text(
                  'Days that are different',
                  style: TendraText.section,
                ),
                const SizedBox(height: TendraSpace.s4),
                const Text(
                  'A day off or different hours on one date, like a family '
                  'event or a school trip.',
                  style: TendraText.bodyS,
                ),
                const SizedBox(height: TendraSpace.s8),
                for (final change in dateChanges)
                  _DateChangeRow(
                    change: change,
                    onTap: () => onEditDateChange(change),
                    onRemove: () => onRemoveDateChange(change),
                  ),
                const SizedBox(height: TendraSpace.s12),
                TendraSecondaryButton(
                  label: 'Add a date change',
                  onPressed: onAddDateChange,
                ),
              ],
            ),
          ),
          const SizedBox(height: TendraSpace.s32),
          if (error != null) FormErrorMessage(message: error),
          TendraPrimaryButton(
            label: 'Save study times',
            loadingLabel: 'Saving',
            isLoading: draft.isSaving,
            onPressed: draft.hasChanges ? onSave : null,
          ),
          if (!draft.hasChanges) ...[
            const SizedBox(height: TendraSpace.s8),
            const Text(
              'No changes to save.',
              textAlign: TextAlign.center,
              style: TendraText.caption,
            ),
          ],
        ],
      ),
    );
  }
}

/// One weekday on a hairline: its times in words, and the calculated total.
class _DayRow extends StatelessWidget {
  const _DayRow({
    required this.weekday,
    required this.windows,
    required this.minutes,
    required this.onTap,
  });

  final int weekday;
  final List<TimeWindow> windows;
  final int minutes;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final times = formatWindows(windows);
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 64),
        padding: const EdgeInsets.symmetric(vertical: TendraSpace.s12),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: TendraColors.line)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(weekdayName(weekday), style: TendraText.titleS),
                  const SizedBox(height: 2),
                  Text(
                    times ?? 'Not available',
                    style: TendraText.bodyS.copyWith(
                      color: times == null
                          ? TendraColors.muted
                          : TendraColors.body,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: TendraSpace.s12),
            if (minutes > 0)
              Text(formatStudyTime(minutes), style: TendraText.label),
            const SizedBox(width: TendraSpace.s4),
            const Icon(Icons.chevron_right, color: TendraColors.muted),
          ],
        ),
      ),
    );
  }
}

/// One date change on a hairline, with a remove button.
class _DateChangeRow extends StatelessWidget {
  const _DateChangeRow({
    required this.change,
    required this.onTap,
    required this.onRemove,
  });

  final AvailabilityException change;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: TendraSpace.s8),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: TendraColors.line)),
        ),
        child: Row(
          children: [
            Icon(
              change.isDayOff ? Icons.event_busy_outlined : Icons.schedule,
              color: TendraColors.forestLight,
              size: 22,
            ),
            const SizedBox(width: TendraSpace.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(formatLongDate(change.date), style: TendraText.titleS),
                  const SizedBox(height: 2),
                  Text(
                    change.isDayOff
                        ? 'Day off'
                        : formatWindows(change.windows)!,
                    style: TendraText.bodyS,
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Remove this date change',
              icon: const Icon(Icons.close, color: TendraColors.muted),
              onPressed: onRemove,
            ),
          ],
        ),
      ),
    );
  }
}
