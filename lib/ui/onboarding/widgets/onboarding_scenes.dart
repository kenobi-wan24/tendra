import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';
import 'package:tendra/ui/core/ui/exam_tree.dart';
import 'package:tendra/ui/core/ui/tendra_status_mark.dart';

// The three onboarding scenes (owner request, 10 Dec 2026: "creative
// onboarding that can attract students and convince them"). Each one is a
// tiny, made-up example of Tendra doing its job, played once when its page
// opens:
//
//   1. Your exams  - an exam's tree grows; the leaf count rises.
//   2. Your time   - sessions drop into the week's study times and stop
//                    before the exam day.
//   3. Your plan   - a session is missed, stays in history as missed, and
//                    its work moves to a new time. Done work stays put.
//
// Every scene is drawn on a 300 x 220 stage and scaled to fit its window.
// They are decoration: the page's words say the same thing.

const _stage = Size(300, 220);

/// Picks the scene for a page and scales it to the space it gets.
class OnboardingScene extends StatelessWidget {
  const OnboardingScene({super.key, required this.index, required this.t});

  final int index;

  /// 0 → 1 over the scene's run.
  final Animation<double> t;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: FittedBox(
        child: SizedBox.fromSize(
          size: _stage,
          child: switch (index) {
            0 => _TreeScene(t: t),
            1 => _WeekScene(t: t),
            _ => _RecoveryScene(t: t),
          },
        ),
      ),
    );
  }
}

/// The part of [t] between [begin] and [end], eased.
double _part(
  double t,
  double begin,
  double end, [
  Curve curve = Curves.easeOutCubic,
]) => curve.transform(((t - begin) / (end - begin)).clamp(0.0, 1.0));

// ---------------------------------------------------------------------------
// 1. The tree

class _TreeScene extends StatefulWidget {
  const _TreeScene({required this.t});

  final Animation<double> t;

  @override
  State<_TreeScene> createState() => _TreeSceneState();
}

class _TreeSceneState extends State<_TreeScene> {
  late final _growth = CurvedAnimation(
    parent: widget.t,
    curve: const Interval(0, 0.75, curve: Curves.easeInOut),
  );

  @override
  void dispose() {
    _growth.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const leaves = 7;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        ExamTree(
          topicCount: 4,
          leaves: leaves,
          leavesToday: 2,
          size: 176,
          growth: _growth,
        ),
        const SizedBox(width: 12),
        Expanded(
          // Shrinks to fit with large system text instead of overflowing.
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.bottomLeft,
            child: AnimatedBuilder(
              animation: widget.t,
              builder: (context, _) {
                final v = widget.t.value;
                final count = (leaves * _part(v, 0.35, 0.9)).round();
                final show = _part(v, 0.05, 0.3);
                return Opacity(
                  opacity: show,
                  child: Transform.translate(
                    offset: Offset(0, 10 * (1 - show)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Biology Unit Test',
                          style: TendraText.titleS.copyWith(fontSize: 15),
                        ),
                        const Text(
                          '4 topics, 4 branches',
                          style: TendraText.caption,
                        ),
                        const SizedBox(height: 14),
                        Text(
                          '$count',
                          style: TendraText.numeralL.copyWith(height: 1),
                        ),
                        Text(
                          count == 1 ? 'leaf grown' : 'leaves grown',
                          style: TendraText.label.copyWith(
                            color: TendraColors.sage,
                          ),
                        ),
                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 2. The week

class _WeekScene extends StatelessWidget {
  const _WeekScene({required this.t});

  final Animation<double> t;

  static const _days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  /// The exam is on Friday: nothing may be planned on or after it.
  static const _examDay = 4;

  /// Study-time windows per day, as (top, height) on a 0–1 day column.
  static const _windows = [
    (0.30, 0.42),
    (0.30, 0.42),
    (0.30, 0.42),
    (0.30, 0.42),
    (0.30, 0.42),
    (0.12, 0.34),
    null,
  ];

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: t,
      builder: (context, _) {
        final v = t.value;
        return Column(
          children: [
            Row(
              children: [
                for (var d = 0; d < 7; d++)
                  Expanded(
                    child: Center(
                      child: Text(
                        _days[d],
                        style: TendraText.label.copyWith(
                          color: d == _examDay
                              ? TendraColors.forest
                              : TendraColors.muted,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Expanded(
              child: Row(
                children: [
                  for (var d = 0; d < 7; d++)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: _dayColumn(d, v),
                      ),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _dayColumn(int d, double v) {
    final window = _windows[d];
    final afterExam = d >= _examDay;
    return LayoutBuilder(
      builder: (context, box) {
        final h = box.maxHeight;
        final children = <Widget>[
          // The day itself: a faint rail.
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: TendraColors.surface.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ];
        if (window != null) {
          final (top, height) = window;
          final show = _part(v, 0.02 + d * 0.04, 0.25 + d * 0.04);
          children.add(
            Positioned(
              left: 0,
              right: 0,
              top: h * top,
              height: h * height,
              child: Opacity(
                opacity: afterExam ? show * 0.45 : show,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(color: TendraColors.sage, width: 1.5),
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),
            ),
          );
          if (!afterExam) {
            // Two sessions drop into each study window, one after another.
            for (var i = 0; i < 2; i++) {
              final start = 0.3 + (d * 2 + i) * 0.05;
              final drop = _part(v, start, start + 0.16, Curves.easeOutBack);
              final blockH = h * height / 2 - 4;
              children.add(
                Positioned(
                  left: 3,
                  right: 3,
                  top: h * top + 2 + i * (blockH + 4) - 18 * (1 - drop),
                  height: blockH,
                  child: Opacity(
                    opacity: drop.clamp(0.0, 1.0),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: i == 0 ? TendraColors.forest : TendraColors.sage,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                ),
              );
            }
          }
        }
        if (d == _examDay) {
          final flag = _part(v, 0.72, 0.9, Curves.easeOutBack);
          children.add(
            Positioned(
              left: 0,
              right: 0,
              bottom: 6,
              child: Transform.scale(
                scale: flag,
                child: Column(
                  children: [
                    const Icon(
                      Icons.flag_rounded,
                      size: 22,
                      color: TendraColors.sunlight,
                    ),
                    Text(
                      'Exam',
                      style: TendraText.caption.copyWith(
                        color: TendraColors.forest,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }
        return Stack(clipBehavior: Clip.none, children: children);
      },
    );
  }
}

// ---------------------------------------------------------------------------
// 3. Recovery

class _RecoveryScene extends StatelessWidget {
  const _RecoveryScene({required this.t});

  final Animation<double> t;

  static const _rowH = 46.0;
  static const _gap = 10.0;

  double _y(int slot) => slot * (_rowH + _gap);

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: t,
      builder: (context, _) {
        final v = t.value;
        final missed = v >= 0.25;
        final move = _part(v, 0.42, 0.8, Curves.easeInOutCubic);
        final settled = v >= 0.8;
        final y = _y(1) + (_y(3) - _y(1)) * move;
        // The moving card swings out a little on its way down, like a branch
        // bending towards a new spot.
        final swing = math.sin(move * math.pi) * 34;

        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: 0,
              right: 0,
              top: _y(0),
              child: const _SceneRow(
                status: TendraStatus.done,
                topic: 'Cells',
                word: 'Done',
              ),
            ),
            // The missed session stays in the history, faded.
            Positioned(
              left: 0,
              right: 0,
              top: _y(1),
              child: Opacity(
                opacity: missed ? 0.55 : 1,
                child: _SceneRow(
                  status: missed ? TendraStatus.missed : TendraStatus.planned,
                  topic: 'Genetics',
                  word: missed ? 'Missed' : 'Monday',
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: _y(2),
              child: const _SceneRow(
                status: TendraStatus.planned,
                topic: 'Mole Concept',
                word: 'Wednesday',
              ),
            ),
            // Its work, moving to a new time.
            if (move > 0)
              Positioned(
                left: swing,
                right: -swing,
                top: y,
                child: Transform.rotate(
                  angle: 0.04 * math.sin(move * math.pi),
                  child: _SceneRow(
                    status: TendraStatus.moved,
                    topic: 'Genetics',
                    word: settled ? 'Thursday' : 'Moving',
                    lifted: !settled,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _SceneRow extends StatelessWidget {
  const _SceneRow({
    required this.status,
    required this.topic,
    required this.word,
    this.lifted = false,
  });

  final TendraStatus status;
  final String topic;
  final String word;

  /// Drawn with a darker outline while it moves.
  final bool lifted;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: _RecoveryScene._rowH,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: TendraColors.surface,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(6),
          topRight: Radius.circular(6),
          bottomLeft: Radius.circular(6),
          bottomRight: Radius.circular(16),
        ),
        border: Border.all(
          color: lifted ? TendraColors.bark : TendraColors.line,
          width: lifted ? 1.5 : 1,
        ),
      ),
      child: Row(
        children: [
          TendraStatusMark(status, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              topic,
              style: TendraText.label.copyWith(fontSize: 14),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Text(
            word,
            style: TendraText.caption.copyWith(
              color:
                  status == TendraStatus.moved || status == TendraStatus.missed
                  ? TendraColors.bark
                  : TendraColors.muted,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
