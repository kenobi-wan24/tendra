import 'package:flutter/material.dart';

import 'package:tendra/domain/models/availability.dart';
import 'package:tendra/ui/availability/widgets/availability_format.dart';
import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';
import 'package:tendra/ui/core/themes/tendra_tokens.dart';
import 'package:tendra/ui/core/ui/tendra_button.dart';

/// Edits one day's study times: a row per window with "From" and "To"
/// buttons that open the clock, a remove button, and "Add a study time".
///
/// It only reports changes; the sheet that owns it checks the rules.
class TimeWindowsEditor extends StatelessWidget {
  const TimeWindowsEditor({
    super.key,
    required this.windows,
    required this.onChanged,
  });

  final List<TimeWindow> windows;
  final ValueChanged<List<TimeWindow>> onChanged;

  void _replace(int index, TimeWindow window) {
    final list = [...windows]..[index] = window;
    onChanged(list);
  }

  void _remove(int index) => onChanged([...windows]..removeAt(index));

  /// A new window after the last one (4:00–6:00 PM for the first).
  void _add() {
    if (windows.isEmpty) {
      onChanged([const TimeWindow.hm(16, 0, 18, 0)]);
      return;
    }
    final lastEnd = windows.map((w) => w.end).reduce((a, b) => a > b ? a : b);
    final start = (lastEnd + 60).clamp(0, 23 * 60);
    onChanged([...windows, TimeWindow(start, start + 60)]);
  }

  Future<int?> _pickTime(BuildContext context, int minutes) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: (minutes ~/ 60) % 24, minute: minutes % 60),
    );
    if (picked == null) return null;
    return picked.hour * 60 + picked.minute;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < windows.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: TendraSpace.s8),
            child: Row(
              children: [
                Expanded(
                  child: _TimeButton(
                    label: 'From',
                    minutes: windows[i].start,
                    onPressed: () async {
                      final start = await _pickTime(context, windows[i].start);
                      if (start != null) {
                        _replace(i, TimeWindow(start, windows[i].end));
                      }
                    },
                  ),
                ),
                const SizedBox(width: TendraSpace.s8),
                Expanded(
                  child: _TimeButton(
                    label: 'To',
                    minutes: windows[i].end,
                    onPressed: () async {
                      final end = await _pickTime(context, windows[i].end);
                      if (end != null) {
                        // 12:00 AM as an end time means midnight tonight.
                        _replace(
                          i,
                          TimeWindow(
                            windows[i].start,
                            end == 0 ? 24 * 60 : end,
                          ),
                        );
                      }
                    },
                  ),
                ),
                IconButton(
                  tooltip: 'Remove this study time',
                  icon: const Icon(Icons.close, color: TendraColors.muted),
                  onPressed: () => _remove(i),
                ),
              ],
            ),
          ),
        if (windows.length < AvailabilityRules.maxWindowsPerDay)
          Align(
            alignment: Alignment.centerLeft,
            child: TendraQuietButton(
              label: windows.isEmpty ? 'Add a study time' : 'Add another time',
              onPressed: _add,
            ),
          ),
      ],
    );
  }
}

/// "From 4:00 PM" as an outlined button that opens the clock.
class _TimeButton extends StatelessWidget {
  const _TimeButton({
    required this.label,
    required this.minutes,
    required this.onPressed,
  });

  final String label;
  final int minutes;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        backgroundColor: TendraColors.surface,
        foregroundColor: TendraColors.forest,
        side: const BorderSide(color: TendraColors.line, width: 1.5),
        minimumSize: const Size(0, TendraSize.buttonHeight),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(TendraRadius.input),
        ),
        alignment: Alignment.centerLeft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: TendraText.caption),
          Text(formatClock(minutes), style: TendraText.titleS),
        ],
      ),
    );
  }
}

/// A rule problem in words, with an icon so colour is not the only signal.
class TimesProblem extends StatelessWidget {
  const TimesProblem({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline, size: 18, color: TendraColors.error),
          const SizedBox(width: TendraSpace.s8),
          Expanded(
            child: Text(
              message,
              style: TendraText.bodyS.copyWith(color: TendraColors.error),
            ),
          ),
        ],
      ),
    );
  }
}
