import 'package:flutter/material.dart';

import 'package:tendra/domain/models/availability.dart';
import 'package:tendra/ui/availability/view_models/availability_view_model.dart';
import 'package:tendra/ui/availability/widgets/availability_format.dart';
import 'package:tendra/ui/availability/widgets/time_windows_editor.dart';
import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';
import 'package:tendra/ui/core/themes/tendra_tokens.dart';
import 'package:tendra/ui/core/ui/tendra_button.dart';

/// Opens the sheet for a date change (PD-008): a day off, or different
/// hours, for one date. Pass [initial] to edit an existing change.
/// Returns null when closed without "Done".
Future<AvailabilityException?> showDateChangeSheet(
  BuildContext context, {
  required DateTime today,
  required WeeklyAvailability weekly,
  AvailabilityException? initial,
}) {
  return showModalBottomSheet<AvailabilityException>(
    context: context,
    isScrollControlled: true,
    builder: (_) =>
        _DateChangeSheet(today: today, weekly: weekly, initial: initial),
  );
}

class _DateChangeSheet extends StatefulWidget {
  const _DateChangeSheet({
    required this.today,
    required this.weekly,
    required this.initial,
  });

  final DateTime today;
  final WeeklyAvailability weekly;
  final AvailabilityException? initial;

  @override
  State<_DateChangeSheet> createState() => _DateChangeSheetState();
}

class _DateChangeSheetState extends State<_DateChangeSheet> {
  DateTime? _date;
  bool _dayOff = true;
  List<TimeWindow> _windows = const [];

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    if (initial != null) {
      _date = initial.date;
      _dayOff = initial.isDayOff;
      _windows = initial.windows;
    }
  }

  AvailabilityException? get _change {
    final date = _date;
    if (date == null) return null;
    return AvailabilityException(
      date: date,
      windows: _dayOff ? const [] : _windows,
    );
  }

  String? get _problem {
    final change = _change;
    if (change == null) return null;
    if (!_dayOff && _windows.isEmpty) {
      return 'Add at least one study time, or choose "Day off".';
    }
    return AvailabilityRules.checkException(
      change,
      today: widget.today,
      dateName: formatLongDate(change.date),
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? widget.today,
      firstDate: widget.today,
      lastDate: widget.today.add(
        const Duration(days: AvailabilityRules.maxExceptionDaysAhead),
      ),
    );
    if (picked == null) return;
    setState(() {
      _date = picked;
      // Start "different hours" from that weekday's usual times.
      if (_windows.isEmpty) _windows = widget.weekly.windowsOn(picked.weekday);
    });
  }

  @override
  Widget build(BuildContext context) {
    final date = _date;
    final problem = _problem;
    final usual = date == null
        ? null
        : formatWindows(widget.weekly.windowsOn(date.weekday));

    return SafeArea(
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
            const Text('DATE CHANGE', style: TendraText.overline),
            const SizedBox(height: TendraSpace.s8),
            Semantics(
              header: true,
              child: const Text(
                'A different day',
                style: TendraText.section,
              ),
            ),
            const SizedBox(height: TendraSpace.s4),
            Text(
              'Change one date only. Your usual week stays the same.',
              style: TendraText.bodyS.copyWith(color: TendraColors.muted),
            ),
            const SizedBox(height: TendraSpace.s16),
            OutlinedButton.icon(
              onPressed: _pickDate,
              icon: const Icon(Icons.calendar_today_outlined, size: 18),
              label: Text(date == null ? 'Choose a date' : formatLongDate(date)),
              style: OutlinedButton.styleFrom(
                backgroundColor: TendraColors.surface,
                foregroundColor: TendraColors.forest,
                side: const BorderSide(color: TendraColors.line, width: 1.5),
                minimumSize: const Size(0, TendraSize.buttonHeight),
                alignment: Alignment.centerLeft,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(TendraRadius.input),
                ),
                textStyle: TendraText.titleS,
              ),
            ),
            if (date != null) ...[
              const SizedBox(height: TendraSpace.s8),
              Text(
                usual == null
                    ? 'Usually you have no study time on this day.'
                    : 'Usually: $usual.',
                style: TendraText.caption,
              ),
              const SizedBox(height: TendraSpace.s16),
              Wrap(
                spacing: TendraSpace.s8,
                children: [
                  ChoiceChip(
                    label: const Text('Day off'),
                    selected: _dayOff,
                    onSelected: (_) => setState(() => _dayOff = true),
                  ),
                  ChoiceChip(
                    label: const Text('Different hours'),
                    selected: !_dayOff,
                    onSelected: (_) => setState(() => _dayOff = false),
                  ),
                ],
              ),
              if (!_dayOff) ...[
                const SizedBox(height: TendraSpace.s16),
                TimeWindowsEditor(
                  windows: _windows,
                  onChanged: (list) => setState(() => _windows = list),
                ),
              ],
            ],
            if (problem != null) ...[
              const SizedBox(height: TendraSpace.s8),
              TimesProblem(message: problem),
            ],
            const SizedBox(height: TendraSpace.s24),
            TendraPrimaryButton(
              label: 'Done',
              onPressed: _change != null && problem == null
                  ? () => Navigator.of(context).pop(_change)
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
