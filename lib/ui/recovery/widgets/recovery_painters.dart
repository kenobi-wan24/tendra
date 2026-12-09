import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:tendra/ui/core/themes/tendra_colors.dart';

/// One unfinished session's journey for the week path (Figma A1).
class PathMove {
  const PathMove({
    required this.fromDay,
    required this.toDay,
    required this.fromMissed,
  });

  /// Index of the day it was planned on.
  final int fromDay;

  /// Index of its new day, or null when it cannot fit yet.
  final int? toDay;

  /// Missed (ring with a slash) or partly done (half-filled ring).
  final bool fromMissed;
}

/// The week path: each unfinished session's arc bends from its old day to
/// its new day; an arc that does not land is work that can't fit yet
/// (Figma A1, approved 9 Dec 2026). With [settled], arcs are solid sage and
/// only the moves that landed are drawn (Figma A4).
///
/// It supports the story; the schedule cards below carry the information,
/// so the drawing is excluded from screen readers and summarised instead.
class WeekPathPainter extends CustomPainter {
  WeekPathPainter({
    required this.dayLabels,
    required this.todayIndex,
    required this.examIndex,
    required this.moves,
    this.settled = false,
  });

  final List<String> dayLabels;
  final int? todayIndex;
  final int? examIndex;
  final List<PathMove> moves;
  final bool settled;

  static const _labelSpace = 22.0;

  @override
  void paint(Canvas canvas, Size size) {
    final n = dayLabels.length;
    final baseline = size.height - _labelSpace - 8;
    const pad = 16.0;
    double dayX(int i) =>
        n <= 1 ? size.width / 2 : pad + i * (size.width - 2 * pad) / (n - 1);

    // Spread several sessions on the same day a little apart.
    final fromSlots = <int, int>{};
    final toSlots = <int, int>{};
    double slot(Map<int, int> slots, int day) {
      final k = slots[day] = (slots[day] ?? -1) + 1;
      return dayX(day) + (k.isEven ? 1 : -1) * ((k + 1) ~/ 2) * 9.0;
    }

    final drawn = [
      for (final m in moves)
        if (!settled || m.toDay != null) m,
    ];
    // Longest arcs first, so shorter ones sit inside them.
    final ordered = [...drawn]
      ..sort((a, b) {
        final la = (a.toDay ?? n) - a.fromDay;
        final lb = (b.toDay ?? n) - b.fromDay;
        return lb.compareTo(la);
      });
    final positions = <PathMove, (double, double?)>{};
    for (final m in ordered) {
      positions[m] = (
        slot(fromSlots, m.fromDay),
        m.toDay == null ? null : slot(toSlots, m.toDay!),
      );
    }

    final top = 10.0;
    final span = baseline - top;

    // Arcs.
    for (final m in ordered) {
      final (x1, x2) = positions[m]!;
      final landed = x2 != null;
      final endX = x2 ?? size.width - 22;
      final width = (endX - x1).abs();
      final height = landed
          ? math.min(span - 8, 18 + width * 0.42)
          : span - 6;
      final path = Path()..moveTo(x1, baseline - 6);
      if (landed) {
        path.cubicTo(
          x1 + width * 0.18,
          baseline - height * 1.3,
          endX - width * 0.18,
          baseline - height * 1.3,
          endX,
          baseline - 6,
        );
      } else {
        path.cubicTo(
          x1 + width * 0.2,
          baseline - height * 1.25,
          endX - width * 0.3,
          top,
          endX,
          top + 12,
        );
      }
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.7
        ..strokeCap = StrokeCap.round
        ..color = settled
            ? TendraColors.sage
            : TendraColors.bark.withValues(alpha: landed ? 0.7 : 0.45);
      if (settled) {
        canvas.drawPath(path, paint);
      } else {
        _dashed(canvas, path, paint, dash: 3, gap: 5);
      }
      if (!landed) {
        _dashedCircle(canvas, Offset(endX, top + 14), 7);
      }
    }

    // Ground line.
    canvas.drawLine(
      Offset(4, baseline),
      Offset(size.width - 4, baseline),
      Paint()
        ..color = TendraColors.bark
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round,
    );

    // Today: the only sunlight on the screen.
    final today = todayIndex;
    if (today != null) {
      canvas.drawCircle(
        Offset(dayX(today), baseline),
        7,
        Paint()..color = TendraColors.sunlight,
      );
    }

    // The exam: a small forest flag.
    final exam = examIndex;
    if (exam != null) {
      final x = dayX(exam);
      final ink = Paint()
        ..color = TendraColors.forest
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(x, baseline), Offset(x, baseline - 34), ink);
      canvas.drawPath(
        Path()
          ..moveTo(x, baseline - 34)
          ..lineTo(x + 15, baseline - 28)
          ..lineTo(x, baseline - 22)
          ..close(),
        Paint()..color = TendraColors.forest,
      );
    }

    // Where each session was, and where it goes.
    for (final m in ordered) {
      final (x1, x2) = positions[m]!;
      _fromMark(canvas, Offset(x1, baseline), missed: m.fromMissed);
      if (x2 != null) {
        canvas.drawCircle(
          Offset(x2, baseline),
          6,
          Paint()..color = TendraColors.forest,
        );
      }
    }

    // Day labels: only days that carry something, so they never crowd.
    final labelled = <int>{
      for (final m in drawn) ...[m.fromDay, ?m.toDay],
      ?today,
      ?exam,
    };
    for (final i in labelled) {
      final isToday = i == today;
      final isExam = i == exam;
      final text = isExam ? 'Exam' : (isToday ? 'Today' : dayLabels[i]);
      final painter = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            fontFamily: 'Manrope',
            fontSize: 12.5,
            fontWeight: isToday || isExam ? FontWeight.w700 : FontWeight.w600,
            color: isToday || isExam ? TendraColors.forest : TendraColors.muted,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final x = (dayX(i) - painter.width / 2).clamp(
        0.0,
        size.width - painter.width,
      );
      painter.paint(canvas, Offset(x, baseline + 10));
    }
  }

  void _fromMark(Canvas canvas, Offset c, {required bool missed}) {
    canvas.drawCircle(c, 6, Paint()..color = TendraColors.surface);
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = missed ? TendraColors.bark : TendraColors.forestLight;
    canvas.drawCircle(c, 6, ring);
    if (missed) {
      canvas.drawLine(
        c + const Offset(-2.4, 2.4),
        c + const Offset(2.4, -2.4),
        Paint()
          ..color = TendraColors.bark
          ..strokeWidth = 1.8
          ..strokeCap = StrokeCap.round,
      );
    } else {
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: 5),
        math.pi / 2,
        math.pi,
        true,
        Paint()..color = TendraColors.sage,
      );
    }
  }

  static void _dashedCircle(Canvas canvas, Offset c, double r) {
    canvas.drawCircle(c, r, Paint()..color = TendraColors.ivory);
    final path = Path()..addOval(Rect.fromCircle(center: c, radius: r));
    _dashed(
      canvas,
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = TendraColors.bark,
      dash: 2.4,
      gap: 2.6,
    );
  }

  @override
  bool shouldRepaint(WeekPathPainter old) =>
      old.dayLabels != dayLabels ||
      old.todayIndex != todayIndex ||
      old.examIndex != examIndex ||
      old.moves != moves ||
      old.settled != settled;
}

/// Draws [path] as dashes.
void _dashed(
  Canvas canvas,
  Path path,
  Paint paint, {
  required double dash,
  required double gap,
}) {
  for (final metric in path.computeMetrics()) {
    var d = 0.0;
    while (d < metric.length) {
      canvas.drawPath(
        metric.extractPath(d, math.min(d + dash, metric.length)),
        paint,
      );
      d += dash + gap;
    }
  }
}

/// A dashed rounded border: work that can't fit yet (Figma A1).
class DashedBorderPainter extends CustomPainter {
  const DashedBorderPainter({this.radius = 18, this.color = TendraColors.bark});

  final double radius;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    ).deflate(0.75);
    _dashed(
      canvas,
      Path()..addRRect(rect),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = color,
      dash: 5,
      gap: 4,
    );
  }

  @override
  bool shouldRepaint(DashedBorderPainter old) =>
      old.radius != radius || old.color != color;
}

/// One block inside a day's study-time track (Figma A2).
class TrackBlock {
  const TrackBlock(this.start, this.end, this.kind);

  /// Minutes after midnight.
  final int start;
  final int end;
  final TrackBlockKind kind;
}

enum TrackBlockKind { planned, moved, choice }

/// A day's study time, with the sessions already in it and the chosen
/// time (Figma A2).
class DayTrackPainter extends CustomPainter {
  const DayTrackPainter({
    required this.from,
    required this.to,
    required this.blocks,
  });

  /// The track's range, in minutes after midnight.
  final int from;
  final int to;
  final List<TrackBlock> blocks;

  @override
  void paint(Canvas canvas, Size size) {
    final range = math.max(1, to - from);
    final bar = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, size.width, size.height),
      const Radius.circular(6),
    );
    canvas.drawRRect(bar, Paint()..color = TendraColors.surface);
    canvas.drawRRect(
      bar.deflate(0.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..color = TendraColors.line,
    );
    for (final b in blocks) {
      final left = (b.start - from) / range * size.width;
      final right = (b.end - from) / range * size.width;
      final r = RRect.fromRectAndRadius(
        Rect.fromLTRB(left + 1.5, 2, right - 1.5, size.height - 2),
        const Radius.circular(4),
      );
      switch (b.kind) {
        case TrackBlockKind.planned:
          canvas.drawRRect(r, Paint()..color = TendraColors.mint);
          canvas.drawRRect(
            r,
            Paint()
              ..style = PaintingStyle.stroke
              ..color = TendraColors.forestLight,
          );
        case TrackBlockKind.moved:
          canvas.drawRRect(r, Paint()..color = TendraColors.forest);
        case TrackBlockKind.choice:
          canvas.drawRRect(
            r,
            Paint()..color = TendraColors.forest.withValues(alpha: 0.25),
          );
          _dashed(
            canvas,
            Path()..addRRect(r),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.5
              ..color = TendraColors.forest,
            dash: 3,
            gap: 2,
          );
      }
    }
  }

  @override
  bool shouldRepaint(DayTrackPainter old) =>
      old.from != from || old.to != to || old.blocks != blocks;
}
