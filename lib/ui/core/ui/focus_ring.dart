import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:tendra/ui/core/themes/tendra_colors.dart';

/// A ring that fills clockwise from the top: studied time on a forest
/// surface (sage means growth). Draw it only where words beside or inside
/// it say the same thing, so the ring never carries meaning alone.
class FocusRing extends StatelessWidget {
  const FocusRing({
    super.key,
    required this.progress,
    this.size = 240,
    this.stroke = 12,
    this.showHead = true,
    this.child,
  });

  /// 0 to 1. Values outside are clamped.
  final double progress;
  final double size;
  final double stroke;

  /// A small paper dot at the end of the filled part.
  final bool showHead;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _RingPainter(
          progress: progress.clamp(0.0, 1.0),
          stroke: stroke,
          showHead: showHead,
        ),
        child: Center(child: child),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.progress,
    required this.stroke,
    required this.showHead,
  });

  final double progress;
  final double stroke;
  final bool showHead;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = (size.shortestSide - stroke) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = TendraColors.onDarkTrack,
    );
    if (progress <= 0) return;

    final sweep = 2 * math.pi * progress;
    canvas.drawArc(
      rect,
      -math.pi / 2,
      sweep,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..color = TendraColors.sage,
    );
    if (!showHead || progress >= 1) return;
    final angle = -math.pi / 2 + sweep;
    canvas.drawCircle(
      center + Offset(math.cos(angle), math.sin(angle)) * radius,
      stroke * 0.32,
      Paint()..color = TendraColors.onDark,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress ||
      old.stroke != stroke ||
      old.showHead != showHead;
}
