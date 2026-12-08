import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import 'package:tendra/routing/routes.dart';
import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/themes/tendra_motion.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';
import 'package:tendra/ui/core/themes/tendra_tokens.dart';
import 'package:tendra/ui/core/ui/tendra_button.dart';
import 'package:tendra/ui/core/ui/tendra_reveal.dart';

/// One onboarding page: a drawing, a title and one short paragraph.
class _OnboardingPage {
  const _OnboardingPage({
    required this.overline,
    required this.asset,
    required this.title,
    required this.body,
  });

  /// Short spaced capitals above the title, as on Welcome.
  final String overline;
  final String asset;
  final String title;
  final String body;
}

const _pages = [
  _OnboardingPage(
    overline: 'YOUR EXAMS',
    asset: 'assets/onboarding/exam_tree.svg',
    title: 'Every exam grows its own tree',
    body:
        'Add an exam and its topics. Each topic becomes a branch, and your '
        'finished study time grows leaves.',
  ),
  _OnboardingPage(
    overline: 'YOUR TIME',
    asset: 'assets/onboarding/study_time.svg',
    title: 'Plan around the time you have',
    body:
        'Tell Tendra when you can study each week. Your plan fits inside '
        'those times and never goes past your exam date.',
  ),
  _OnboardingPage(
    overline: 'YOUR PLAN',
    asset: 'assets/onboarding/recovery.svg',
    title: 'Missed a session? Your plan can grow around it',
    body:
        'You review every change before it happens. Finished work always '
        'stays.',
  ),
];

/// The three onboarding pages (Figma AUTH-02a, b and c), shown after
/// "Get started" on Welcome and before Sign up.
///
/// Layout: "Step 1 of 3", a three-part progress bar and "Skip" at the top;
/// the drawing, title and paragraph in the middle; one main button at the
/// bottom.
///
/// Motion: the page arrives in steps, the progress bar fills as you swipe,
/// and while swiping the drawing moves more slowly than the words (a soft
/// depth effect). With "reduce motion" on, pages simply switch.
///
/// Nothing is saved here: the pages only explain how Tendra works.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with SingleTickerProviderStateMixin {
  final _controller = PageController();
  late final _entrance = AnimationController(
    vsync: this,
    duration: TendraMotion.authEntrance,
  );
  var _started = false;
  var _page = 0;

  bool get _onLastPage => _page == _pages.length - 1;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) _started = startEntrance(context, _entrance);
  }

  @override
  void dispose() {
    _controller.dispose();
    _entrance.dispose();
    super.dispose();
  }

  void _goTo(int page) {
    if (TendraMotion.reduced(context)) {
      _controller.jumpToPage(page);
    } else {
      _controller.animateToPage(
        page,
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeInOutCubic,
      );
    }
  }

  void _next() => _onLastPage ? _finish() : _goTo(_page + 1);

  /// Sign up takes this screen's place, so Back on Sign up returns to
  /// Welcome instead of the last onboarding page.
  void _finish() => context.pushReplacement(Routes.signUp);

  /// The page position while swiping, e.g. 1.4 between pages 2 and 3.
  double get _position {
    if (_controller.hasClients && _controller.position.haveDimensions) {
      return _controller.page ?? _page.toDouble();
    }
    return _page.toDouble();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = TendraMotion.reduced(context);

    return PopScope(
      // The phone's Back button goes to the previous page first. On the
      // first page it leaves onboarding as usual.
      canPop: _page == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _goTo(_page - 1);
      },
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              TendraSpace.page,
              TendraSpace.s8,
              TendraSpace.page,
              TendraSpace.s24,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TendraReveal(
                  animation: _entrance,
                  end: 0.5,
                  offset: const Offset(0, -6),
                  child: AnimatedBuilder(
                    animation: _controller,
                    builder: (context, _) => _StepHeader(
                      page: _page,
                      position: _position,
                      pageCount: _pages.length,
                      onSkip: _finish,
                    ),
                  ),
                ),
                const SizedBox(height: TendraSpace.s24),
                Expanded(
                  child: TendraReveal(
                    animation: _entrance,
                    begin: 0.1,
                    end: 0.8,
                    offset: const Offset(0, 24),
                    child: PageView.builder(
                      controller: _controller,
                      itemCount: _pages.length,
                      onPageChanged: (page) => setState(() => _page = page),
                      itemBuilder: (context, index) => AnimatedBuilder(
                        animation: _controller,
                        builder: (context, _) => _OnboardingPageView(
                          page: _pages[index],
                          // How far this page is from the centre: 0 when
                          // fully shown, ±1 when a whole page away.
                          offset: reduced ? 0 : (_position - index),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: TendraSpace.s16),
                TendraReveal(
                  animation: _entrance,
                  begin: 0.35,
                  end: 1,
                  child: TendraPrimaryButton(
                    label: _onLastPage ? 'Create account' : 'Next',
                    icon: Icons.arrow_forward,
                    onPressed: _next,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "Step 1 of 3", a three-part progress bar that fills as the student
/// swipes, and "Skip". The words carry the meaning; the bar repeats it.
class _StepHeader extends StatelessWidget {
  const _StepHeader({
    required this.page,
    required this.position,
    required this.pageCount,
    required this.onSkip,
  });

  final int page;
  final double position;
  final int pageCount;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final fill = Theme.of(context).colorScheme.primary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Semantics(
                liveRegion: true,
                child: Text(
                  'Step ${page + 1} of $pageCount',
                  style: TendraText.label.copyWith(color: TendraColors.muted),
                ),
              ),
            ),
            TendraQuietButton(
              label: 'Skip',
              underline: false,
              onPressed: onSkip,
            ),
          ],
        ),
        const SizedBox(height: TendraSpace.s8),
        ExcludeSemantics(
          child: Row(
            children: [
              for (var i = 0; i < pageCount; i++) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(
                  child: _Segment(
                    // Segment i is full once page i is reached, and fills
                    // part-way while swiping towards it.
                    amount: (position - i + 1).clamp(0.0, 1.0),
                    color: fill,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({required this.amount, required this.color});

  final double amount;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(2),
      child: SizedBox(
        height: 4,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: TendraColors.line),
            FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: amount,
              child: ColoredBox(color: color),
            ),
          ],
        ),
      ),
    );
  }
}

/// One page: the drawing on the page itself (no box: boxes are only for
/// things the student taps), then a centred overline, title and paragraph.
class _OnboardingPageView extends StatelessWidget {
  const _OnboardingPageView({required this.page, required this.offset});

  final _OnboardingPage page;

  /// Distance from the centre in pages (0 = fully shown).
  final double offset;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final distance = offset.abs().clamp(0.0, 1.0);
    // Words fade faster than the page slides, so two titles never overlap.
    final textOpacity = (1 - distance * 1.6).clamp(0.0, 1.0);

    return LayoutBuilder(
      builder: (context, box) {
        // The drawing takes up to about half the page height, and less on
        // short screens or with large system text.
        final drawingHeight = (box.maxHeight * 0.48).clamp(140.0, 280.0);

        // Scrolls when the text is too tall (large system text, small
        // phones); otherwise the content sits in the middle of the page.
        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // The drawing is decoration: the words say the same.
                ExcludeSemantics(
                  child: SizedBox(
                    height: drawingHeight,
                    // Depth: the drawing lags behind the page while
                    // swiping and shrinks slightly as it leaves.
                    child: Transform.translate(
                      offset: Offset(offset * width * 0.35, 0),
                      child: Transform.scale(
                        scale: 1 - distance * 0.1,
                        child: SvgPicture.asset(page.asset),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: TendraSpace.s32),
                Opacity(
                  opacity: textOpacity,
                  child: Transform.translate(
                    // The words move a little further than the page.
                    offset: Offset(-offset * 32, 0),
                    child: Column(
                      children: [
                        Text(
                          page.overline,
                          style: TendraText.overline,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: TendraSpace.s12),
                        Semantics(
                          header: true,
                          child: Text(
                            page.title,
                            style: TendraText.section.copyWith(
                              fontSize: 28,
                              height: 34 / 28,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                        const SizedBox(height: TendraSpace.s12),
                        Text(
                          page.body,
                          style: TendraText.body,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
