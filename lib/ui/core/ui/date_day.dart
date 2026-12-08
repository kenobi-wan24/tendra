import 'package:flutter/material.dart';

import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';
import 'package:tendra/ui/core/themes/tendra_tokens.dart';

/// One day in the date ruler above a schedule (Figma: "Tendra 2 / Date day").
///
///   Wed      weekday
///   (4)      date in a 40 px disc
///   ___      small load bar: study is planned that day
///
/// The cell is 48 wide, so seven fit across the page.
///
/// - Today: outlined disc and a sunlight bar.
/// - Selected: filled forest disc.
/// - Unavailable: muted, struck-through date and no bar. The day's own row
///   also says "Unavailable" in words.
class DateDay extends StatelessWidget {
  const DateDay({
    super.key,
    required this.weekday,
    required this.date,
    this.isToday = false,
    this.isSelected = false,
    this.isUnavailable = false,
    this.hasStudy = true,
    this.onTap,
  });

  /// Short weekday, e.g. "Wed".
  final String weekday;

  /// Day of the month, e.g. "4".
  final String date;

  final bool isToday;
  final bool isSelected;

  /// The student has no study time that day.
  final bool isUnavailable;

  /// Whether any study is planned that day (shows the load bar).
  final bool hasStudy;

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final showBar = hasStudy && !isUnavailable;

    final dateColor = isSelected
        ? TendraColors.onDark
        : isUnavailable
        ? TendraColors.muted
        : TendraColors.forest;

    // What a screen reader says, since the marks are visual only.
    final description = [
      '$weekday $date',
      if (isToday) 'today',
      if (isUnavailable) 'unavailable' else if (hasStudy) 'study planned',
    ].join(', ');

    return Semantics(
      button: onTap != null,
      selected: isSelected,
      label: description,
      excludeSemantics: true,
      // The cell has a fixed width, so very large system text is capped.
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(TendraRadius.input),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 88),
            child: SizedBox(
              width: 48,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(weekday, maxLines: 1, style: TendraText.caption),
                  const SizedBox(height: TendraSpace.s4),
                  Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isSelected ? TendraColors.forest : null,
                      border: isToday && !isSelected
                          ? Border.all(color: TendraColors.forest, width: 1.5)
                          : null,
                    ),
                    child: Text(
                      date,
                      maxLines: 1,
                      style: TextStyle(
                        fontFamily: TendraFonts.serif,
                        fontSize: 21,
                        height: 26 / 21,
                        color: dateColor,
                        decoration: isUnavailable
                            ? TextDecoration.lineThrough
                            : null,
                        decorationColor: dateColor,
                      ),
                    ),
                  ),
                  const SizedBox(height: TendraSpace.s4),
                  // The bar keeps its space when hidden so dates stay level.
                  Container(
                    width: 18,
                    height: 4,
                    decoration: BoxDecoration(
                      color: !showBar
                          ? Colors.transparent
                          : isToday
                          ? TendraColors.sunlight
                          : TendraColors.sage,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
