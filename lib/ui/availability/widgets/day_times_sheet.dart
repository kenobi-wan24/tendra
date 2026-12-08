import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:tendra/domain/models/availability.dart';
import 'package:tendra/ui/availability/view_models/availability_view_model.dart';
import 'package:tendra/ui/availability/widgets/time_windows_editor.dart';
import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';
import 'package:tendra/ui/core/themes/tendra_tokens.dart';
import 'package:tendra/ui/core/ui/tendra_button.dart';
import 'package:tendra/ui/home/view_models/home_view_model.dart';

/// What the day sheet returns: the day's new times, and other days that
/// should get the same times ("Same as Monday", Annex A R-02).
typedef DayTimesResult = ({List<TimeWindow> windows, Set<int> alsoOn});

/// Opens the sheet for one weekday's study times. Returns null when the
/// student closes it without pressing "Done".
Future<DayTimesResult?> showDayTimesSheet(
  BuildContext context, {
  required int weekday,
  required List<TimeWindow> windows,
}) {
  return showModalBottomSheet<DayTimesResult>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _DayTimesSheet(weekday: weekday, initial: windows),
  );
}

class _DayTimesSheet extends StatefulWidget {
  const _DayTimesSheet({required this.weekday, required this.initial});

  final int weekday;
  final List<TimeWindow> initial;

  @override
  State<_DayTimesSheet> createState() => _DayTimesSheetState();
}

class _DayTimesSheetState extends State<_DayTimesSheet> {
  late List<TimeWindow> _windows = [...widget.initial];
  final _alsoOn = <int>{};

  String get _dayName => weekdayName(widget.weekday);

  String? get _problem =>
      AvailabilityRules.checkDay(_windows, dayName: _dayName);

  int get _minutes => _windows
      .where((w) => w.end > w.start)
      .fold(0, (sum, w) => sum + w.minutes);

  void _done() {
    if (_problem != null) return;
    Navigator.of(context).pop<DayTimesResult>((
      windows: [..._windows]..sort(),
      alsoOn: _alsoOn,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final problem = _problem;
    final plural = '${_dayName}s';

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          TendraSpace.page,
          0,
          TendraSpace.page,
          TendraSpace.s24 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('STUDY TIMES', style: TendraText.overline),
            const SizedBox(height: TendraSpace.s8),
            Semantics(
              header: true,
              child: Text(_dayName, style: TendraText.section),
            ),
            const SizedBox(height: TendraSpace.s4),
            Text(
              _windows.isEmpty
                  ? 'Not available on $plural.'
                  : '${formatStudyTime(_minutes)} on $plural.',
              style: TendraText.bodyS.copyWith(color: TendraColors.muted),
            ),
            const SizedBox(height: TendraSpace.s16),
            TimeWindowsEditor(
              windows: _windows,
              onChanged: (list) => setState(() => _windows = list),
            ),
            if (problem != null) ...[
              const SizedBox(height: TendraSpace.s8),
              TimesProblem(message: problem),
            ],
            const SizedBox(height: TendraSpace.s24),
            const Text('ALSO USE THESE TIMES ON', style: TendraText.overline),
            const SizedBox(height: TendraSpace.s8),
            Wrap(
              spacing: TendraSpace.s8,
              runSpacing: TendraSpace.s8,
              children: [
                for (var day = DateTime.monday; day <= DateTime.sunday; day++)
                  if (day != widget.weekday)
                    FilterChip(
                      label: Text(
                        DateFormat('EEE').format(DateTime(2024, 1, day)),
                      ),
                      tooltip: weekdayName(day),
                      selected: _alsoOn.contains(day),
                      showCheckmark: true,
                      onSelected: (on) => setState(
                        () => on ? _alsoOn.add(day) : _alsoOn.remove(day),
                      ),
                    ),
              ],
            ),
            const SizedBox(height: TendraSpace.s24),
            TendraPrimaryButton(
              label: 'Done',
              onPressed: problem == null ? _done : null,
            ),
          ],
        ),
      ),
    );
  }
}
