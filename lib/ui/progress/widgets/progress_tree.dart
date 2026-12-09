import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';

/// One branch of the Progress tree: one topic.
class TreeBranch {
  const TreeBranch({
    required this.name,
    required this.percent,
    required this.fraction,
    this.leaves = 0,
    this.leavesToday = 0,
  });

  final String name;

  /// "58%", or "–" when the topic has no estimate.
  final String percent;

  /// Studied / estimated, 0 to 1. The solid part of the branch.
  final double fraction;

  /// Finished sessions of 15+ minutes (M23). Today's are drawn in
  /// sunlight.
  final int leaves;
  final int leavesToday;
}

/// The exam as a tree (Progress Overview, approved 9 Dec 2026):
///
/// - each branch is a topic,
/// - the solid part is time studied, the dotted part is time still to
///   study,
/// - each leaf is a finished session.
///
/// It only draws the numbers it is given. Screen readers skip it: the
/// topic list below says the same in words.
class ProgressTree extends StatelessWidget {
  const ProgressTree({super.key, required this.branches});

  /// The most branches drawn. Every topic is still listed below the tree.
  static const maxBranches = 6;

  /// The most leaves drawn on one branch.
  static const maxLeaves = 8;

  static const height = 280.0;

  final List<TreeBranch> branches;

  @override
  Widget build(BuildContext context) {
    final shown = branches.take(maxBranches).toList();
    return ExcludeSemantics(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(constraints.maxWidth, height);
          final shapes = [
            for (var i = 0; i < shown.length; i++)
              _BranchShape.at(i, shown.length, size),
          ];
          return SizedBox(
            height: height,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _TreePainter(branches: shown, shapes: shapes),
                  ),
                ),
                for (var i = 0; i < shown.length; i++)
                  _label(shown[i], shapes[i], size),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _label(TreeBranch branch, _BranchShape shape, Size size) {
    final left = shape.side < 0;
    final text = Column(
      crossAxisAlignment: left
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          branch.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: left ? TextAlign.left : TextAlign.right,
          style: TendraText.label.copyWith(color: TendraColors.forest),
        ),
        Text(branch.percent, style: TendraText.caption),
      ],
    );
    final width = size.width / 2 - 28;
    final top = math.max(0.0, shape.tip.dy - 46);
    return left
        ? Positioned(left: 0, top: top, width: width, child: text)
        : Positioned(right: 0, top: top, width: width, child: text);
  }
}

/// Where one branch sits: it starts on the trunk and ends at its tip.
class _BranchShape {
  const _BranchShape(this.start, this.control, this.tip, this.side);

  /// Branches alternate left and right, from the bottom up.
  factory _BranchShape.at(int index, int count, Size size) {
    final cx = size.width / 2;
    final t = count == 1 ? 0.5 : index / (count - 1);
    final startY = (size.height - 52) - t * (size.height - 52 - 92);
    final side = index.isEven ? -1.0 : 1.0;
    final reach = (size.width / 2 - 30) * 0.8;
    final tip = Offset(cx + side * reach, math.max(54.0, startY - 62));
    final control = Offset(cx + side * reach * 0.5, startY - 8);
    return _BranchShape(Offset(cx, startY), control, tip, side);
  }

  final Offset start;
  final Offset control;
  final Offset tip;
  final double side;

  Offset pointAt(double t) {
    final u = 1 - t;
    return start * (u * u) + control * (2 * u * t) + tip * (t * t);
  }

  Offset tangentAt(double t) =>
      (control - start) * (2 * (1 - t)) + (tip - control) * (2 * t);
}

class _TreePainter extends CustomPainter {
  _TreePainter({required this.branches, required this.shapes});

  final List<TreeBranch> branches;
  final List<_BranchShape> shapes;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final ground = size.height - 4;

    canvas.drawLine(
      Offset(cx - 110, ground),
      Offset(cx + 110, ground),
      Paint()
        ..color = TendraColors.bark.withValues(alpha: 0.45)
        ..strokeWidth = 1.5
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      Path()
        ..moveTo(cx, ground)
        ..quadraticBezierTo(cx - 6, size.height * 0.55, cx + 2, 30),
      Paint()
        ..color = TendraColors.bark
        ..strokeWidth = 8
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke,
    );

    for (var i = 0; i < branches.length; i++) {
      _paintBranch(canvas, branches[i], shapes[i]);
    }
  }

  void _paintBranch(Canvas canvas, TreeBranch branch, _BranchShape shape) {
    final f = branch.fraction.clamp(0.0, 1.0);
    final color = f >= 1 ? TendraColors.forest : TendraColors.sage;

    // Dotted: what is still to study.
    if (f < 1) {
      final dot = Paint()..color = TendraColors.sage;
      for (var t = f; t <= 1.0; t += 0.045) {
        canvas.drawCircle(shape.pointAt(t), 1.6, dot);
      }
      canvas.drawCircle(shape.tip, 5, Paint()..color = TendraColors.surface);
      canvas.drawCircle(
        shape.tip,
        5,
        Paint()
          ..color = TendraColors.sage
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8,
      );
    }

    // Solid: what was studied.
    if (f > 0) {
      final solid = Path()..moveTo(shape.start.dx, shape.start.dy);
      const steps = 24;
      for (var s = 1; s <= steps; s++) {
        final p = shape.pointAt(f * s / steps);
        solid.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(
        solid,
        Paint()
          ..color = color
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..style = PaintingStyle.stroke,
      );
    }

    // Leaves along the branch, today's last.
    final count = math.min(branch.leaves, ProgressTree.maxLeaves);
    final todayFrom = count - math.min(branch.leavesToday, count);
    // Leaves sit on the solid part (a sliver when almost nothing is done).
    final reach = math.max(f, 0.15);
    for (var k = 0; k < count; k++) {
      final t = reach * (0.22 + 0.74 * (k + 0.5) / count);
      final p = shape.pointAt(t);
      final d = shape.tangentAt(t);
      final angle = math.atan2(d.dy, d.dx) + (k.isEven ? -0.9 : 0.9);
      _leaf(canvas, p, angle, k >= todayFrom ? TendraColors.sunlight : color);
    }
  }

  void _leaf(Canvas canvas, Offset at, double angle, Color color) {
    const s = 20.0;
    canvas.save();
    canvas.translate(at.dx, at.dy);
    canvas.rotate(angle);
    final leaf = Path()
      ..moveTo(0, 0)
      ..cubicTo(s * 0.28, -s * 0.45, s * 0.72, -s * 0.45, s, 0)
      ..cubicTo(s * 0.72, s * 0.45, s * 0.28, s * 0.45, 0, 0)
      ..close();
    canvas.drawPath(leaf, Paint()..color = color);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_TreePainter old) =>
      old.branches != branches || old.shapes.length != shapes.length;
}
