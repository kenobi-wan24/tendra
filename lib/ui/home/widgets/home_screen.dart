import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/themes/tendra_motion.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';
import 'package:tendra/ui/core/themes/tendra_tokens.dart';
import 'package:tendra/ui/core/ui/pip_niche.dart';
import 'package:tendra/ui/core/ui/tendra_reveal.dart';
import 'package:tendra/ui/core/ui/tendra_wordmark.dart';
import 'package:tendra/ui/home/view_models/home_view_model.dart';
import 'package:tendra/ui/home/widgets/home_needs_you.dart';
import 'package:tendra/ui/home/widgets/home_next_exam.dart';
import 'package:tendra/ui/home/widgets/home_next_step.dart';
import 'package:tendra/ui/home/widgets/home_today.dart';
import 'package:tendra/ui/home/widgets/home_week.dart';

/// Home tab View (HOME-02, first-time Home: no study plan yet).
///
///   Tendra
///   TUESDAY, DECEMBER 8
///   Good morning, *Maya.*   [Pip]    (name in italic bark; Pip waves
///                                     once, in its niche, then idles)
///   [ needs you ] one box, a row per thing waiting on the student
///   [ Your next step ] before a plan exists, or
///   [ Up next ] forest card once one does, then "Later today" rows
///   NEXT EXAM  [ tree, countdown, prep branch ] paper card
///   THIS WEEK  [ seven days ] paper card
///
/// Cards redesign approved by the owner on 10 Dec 2026.
///
/// A View only draws the UI state it gets from [HomeViewModel] and forwards
/// taps; it contains no business logic. Once study plans exist, "Your next
/// step" is replaced by Today's focus.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with SingleTickerProviderStateMixin {
  late final _entrance = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  );

  /// The tree's own part of the entrance: it grows after the page arrives.
  late final _treeGrowth = CurvedAnimation(
    parent: _entrance,
    curve: const Interval(0.3, 1),
  );

  var _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) _started = startEntrance(context, _entrance);
  }

  @override
  void dispose() {
    _treeGrowth.dispose();
    _entrance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(homeViewModelProvider);
    final nextExam = state.nextExam;

    return SafeArea(
      bottom: false,
      // Home is short, so everything is built at once (a ListView would
      // only build what is near the screen).
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          TendraSpace.page,
          TendraSpace.s12,
          TendraSpace.page,
          TendraSpace.s32,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TendraReveal(
              animation: _entrance,
              end: 0.3,
              offset: const Offset(0, -6),
              // Notifications are not in the MVP, so there is no bell
              // (owner decision, 10 Dec 2026).
              child: const Align(
                alignment: Alignment.centerLeft,
                child: TendraWordmark(),
              ),
            ),
            const SizedBox(height: TendraSpace.s24),
            TendraReveal(
              animation: _entrance,
              begin: 0.05,
              end: 0.4,
              child: _Greeting(state: state),
            ),
            const SizedBox(height: TendraSpace.s24),
            if (state.isLoadingExams)
              const Padding(
                padding: EdgeInsets.only(top: TendraSpace.s48),
                child: Center(child: CircularProgressIndicator()),
              )
            else ...[
              // Sessions whose time passed come first: they need the
              // student before anything else (M16).
              const HomeNeedsYou(),
              TendraReveal(
                animation: _entrance,
                begin: 0.15,
                end: 0.55,
                offset: const Offset(0, 20),
                // Once a plan has sessions still to come, Today's focus
                // takes this place (HOME-01); until then, the next step.
                child: state.hasPlan
                    ? const HomeToday()
                    : HomeNextStepPanel(state: state),
              ),
              if (nextExam != null) ...[
                const SizedBox(height: TendraSpace.s24),
                TendraReveal(
                  animation: _entrance,
                  begin: 0.25,
                  end: 0.65,
                  offset: const Offset(0, 20),
                  child: HomeNextExam(state: state, treeGrowth: _treeGrowth),
                ),
              ],
              const SizedBox(height: TendraSpace.s24),
              TendraReveal(
                animation: _entrance,
                begin: 0.35,
                end: 0.75,
                offset: const Offset(0, 20),
                child: HomeWeek(state: state),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// "TUESDAY, DECEMBER 8" over "Good morning, *Maya.*" — the name in italic
/// bark, like the tagline on Welcome.
class _Greeting extends StatelessWidget {
  const _Greeting({required this.state});

  final HomeUiState state;

  @override
  Widget build(BuildContext context) {
    final name = state.greetingName;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(state.dateLabel, style: TendraText.overline),
              const SizedBox(height: TendraSpace.s8),
              Semantics(
                header: true,
                child: Text.rich(
                  TextSpan(
                    text: state.greetingStart,
                    children: [
                      if (name != null)
                        TextSpan(
                          text: name,
                          style: const TextStyle(
                            fontStyle: FontStyle.italic,
                            color: TendraColors.bark,
                          ),
                        ),
                    ],
                  ),
                  // 28, not 36: "Good afternoon," stays on one line
                  // beside Pip's window, and the name goes under it.
                  style: TendraText.headline.copyWith(
                    fontSize: 28,
                    height: 34 / 28,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: TendraSpace.s12),
        // Pip's one appearance on Home (D3: no words of its own here).
        const PipNiche(size: PipNicheSize.medium, lively: true),
      ],
    );
  }
}
