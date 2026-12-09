import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:tendra/ui/core/themes/tendra_colors.dart';

/// An exam drawn as a small tree (Tendra's signature metaphor):
///
/// - the trunk is the exam,
/// - each branch is one topic,
/// - each leaf is one completed session of 15+ confirmed focused minutes
///   (M23, approved 9 Dec 2026). There are no partly grown leaves.
///
/// Leaves earned today are sunlight yellow; older leaves are sage green.
///
/// The widget only draws the numbers it is given. It never invents growth:
/// with no study yet, the branches are bare. It is decoration for screen
/// readers, so always put a sentence beside it that says the same thing,
/// e.g. "3 topics. 5 leaves grown, 2 of them today."
class ExamTree extends StatelessWidget {
  const ExamTree({
    super.key,
    required this.topicCount,
    this.leaves = 0,
    this.leavesToday = 0,
    this.size = 120,
    this.growth,
  }) : assert(leavesToday <= leaves, 'Today\'s leaves are part of the total');

  /// The most branches drawn. More topics are mentioned in words.
  static const maxBranches = 6;

  /// Leaf spots on each branch, so at most 24 leaves are drawn.
  static const leavesPerBranch = 4;

  /// One branch per topic (only the first [maxBranches] are drawn).
  final int topicCount;

  /// All leaves earned for this exam, today's included.
  final int leaves;

  /// How many of [leaves] were earned today.
  final int leavesToday;

  /// Width of the drawing. The height follows (7 : 8).
  final double size;

  /// Optional 0 → 1 entrance: branches grow out, then leaves open one by
  /// one. Null draws the finished tree.
  final Animation<double>? growth;

  /// Branches actually drawn.
  int get branchesDrawn => math.min(topicCount, maxBranches);

  /// Leaves actually drawn (limited by the spots on the drawn branches).
  int get leavesDrawn => math.min(leaves, branchesDrawn * leavesPerBranch);

  @override
  Widget build(BuildContext context) {
    final drawn = leavesDrawn;
    return ExcludeSemantics(
      child: SizedBox(
        width: size,
        height: size * 7 / 8,
        child: CustomPaint(
          painter: _TreePainter(
            branches: branchesDrawn,
            leaves: drawn,
            // When not every leaf fits, today's leaves are still shown.
            leavesToday: math.min(leavesToday, drawn),
            growth: growth,
          ),
        ),
      ),
    );
  }
}

class _TreePainter extends CustomPainter {
  _TreePainter({
    required this.branches,
    required this.leaves,
    required this.leavesToday,
    required this.growth,
  }) : super(repaint: growth);

  final int branches;
  final int leaves;
  final int leavesToday;
  final Animation<double>? growth;

  // The drawing is designed in a 160 × 140 box and scaled to fit.
  static const _designWidth = 160.0;
  static const _centerX = 80.0;
  static const _groundY = 132.0;
  static const _topY = 26.0;

  @override
  void paint(Canvas canvas, Size size) {
    final g = growth?.value ?? 1;
    canvas.save();
    canvas.scale(size.width / _designWidth);

    final wood = Paint()
      ..color = TendraColors.bark
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    // Ground line.
    canvas.drawPath(
      Path()
        ..moveTo(18, _groundY)
        ..quadraticBezierTo(_centerX, _groundY - 5, 142, _groundY),
      Paint()
        ..color = TendraColors.bark.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 2,
    );

    // Trunk: grows upwards during the first part of the entrance.
    final trunkT = const Interval(
      0,
      0.35,
      curve: Curves.easeOutCubic,
    ).transform(g);
    final trunk = Path()
      ..moveTo(_centerX, _groundY)
      ..cubicTo(77, 100, 83, 70, _centerX, _topY);
    _drawPartial(canvas, trunk, trunkT, wood..strokeWidth = 5.5);
    if (trunkT >= 1) {
      // A small bud at the top: the exam still growing.
      canvas.drawCircle(
        const Offset(_centerX, _topY - 2),
        3.2,
        Paint()..color = TendraColors.bark,
      );
    }

    // Branches, bottom to top, alternating left and right.
    final shapes = [for (var i = 0; i < branches; i++) _branch(i, branches)];
    final branchT = const Interval(
      0.2,
      0.6,
      curve: Curves.easeOutCubic,
    ).transform(g);
    wood.strokeWidth = 3.2;
    for (final branch in shapes) {
      _drawPartial(canvas, branch.path, branchT, wood);
    }

    // Leaves: the first one on every branch tip, then the next spot on
    // every branch, and so on, so growth spreads across all topics.
    final spots = <_LeafSpot>[
      for (var slot = 0; slot < ExamTree.leavesPerBranch; slot++)
        for (final branch in shapes) branch.spot(slot),
    ];
    for (var k = 0; k < leaves && k < spots.length; k++) {
      final start = 0.5 + 0.4 * k / math.max(leaves, 1);
      final scale = Interval(
        start,
        math.min(1, start + 0.2),
        curve: Curves.easeOutBack,
      ).transform(g);
      if (scale <= 0) continue;
      // The newest leaves are the last ones grown: today's.
      final isToday = k >= leaves - leavesToday;
      _drawLeaf(canvas, spots[k], scale, isToday);
    }

    canvas.restore();
  }

  /// Branch [i] of [n]: lower branches are longer, like a real tree.
  _Branch _branch(int i, int n) {
    final step = n > 1 ? i / (n - 1) : 0.5;
    final y = 112 - step * 66;
    final side = i.isEven ? -1.0 : 1.0;
    final length = 54 - step * 20;
    final start = Offset(_centerX, y);
    final control = Offset(_centerX + side * length * 0.5, y - 3);
    final tip = Offset(_centerX + side * length, y - 22);
    return _Branch(start, control, tip, side);
  }

  void _drawPartial(Canvas canvas, Path path, double t, Paint paint) {
    if (t <= 0) return;
    if (t >= 1) {
      canvas.drawPath(path, paint);
      return;
    }
    for (final metric in path.computeMetrics()) {
      canvas.drawPath(metric.extractPath(0, metric.length * t), paint);
    }
  }

  void _drawLeaf(Canvas canvas, _LeafSpot spot, double scale, bool isToday) {
    // An almond-shaped leaf, 18 long, pointing along +x before rotation.
    final leaf = Path()
      ..moveTo(0, 0)
      ..cubicTo(4, -6.5, 12, -7.5, 18, 0)
      ..cubicTo(12, 5.5, 4, 5.5, 0, 0)
      ..close();
    canvas.save();
    canvas.translate(spot.position.dx, spot.position.dy);
    canvas.rotate(spot.angle);
    canvas.scale(scale);
    canvas.drawPath(
      leaf,
      Paint()..color = isToday ? TendraColors.sunlight : TendraColors.sage,
    );
    // Midrib, so the leaf reads as a leaf at small sizes.
    canvas.drawLine(
      const Offset(2, 0),
      const Offset(13, 0),
      Paint()
        ..color = TendraColors.forest.withValues(alpha: 0.35)
        ..strokeWidth = 1
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_TreePainter old) =>
      old.branches != branches ||
      old.leaves != leaves ||
      old.leavesToday != leavesToday ||
      old.growth != growth;
}

/// One branch as a quadratic curve from the trunk to its tip.
class _Branch {
  _Branch(this.start, this.control, this.tip, this.side)
    : path = Path()
        ..moveTo(start.dx, start.dy)
        ..quadraticBezierTo(control.dx, control.dy, tip.dx, tip.dy);

  final Offset start;
  final Offset control;
  final Offset tip;

  /// -1 for a left branch, 1 for a right branch.
  final double side;
  final Path path;

  Offset _point(double t) {
    final u = 1 - t;
    return start * (u * u) + control * (2 * u * t) + tip * (t * t);
  }

  double _direction(double t) {
    final d = (control - start) * (2 * (1 - t)) + (tip - control) * (2 * t);
    return math.atan2(d.dy, d.dx);
  }

  /// Leaf spot [slot]: 0 is the tip, then pairs along the branch, one
  /// leaning up and one leaning down.
  _LeafSpot spot(int slot) {
    // Turning by `up` points a leaf towards the sky on either side.
    final up = side > 0 ? -0.85 : 0.85;
    const along = [1.0, 0.7, 0.55, 0.32];
    final lean = [0.0, up, -up * 0.8, up * 0.9];
    final t = along[slot];
    return _LeafSpot(_point(t), _direction(t) + lean[slot]);
  }
}

class _LeafSpot {
  const _LeafSpot(this.position, this.angle);

  final Offset position;
  final double angle;
}
