import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import 'package:tendra/routing/routes.dart';
import 'package:tendra/ui/core/themes/tendra_colors.dart';
import 'package:tendra/ui/core/themes/tendra_theme.dart';
import 'package:tendra/ui/core/themes/tendra_tokens.dart';
import 'package:tendra/ui/core/ui/tendra_button.dart';

/// One onboarding page: a drawing, a title and one short paragraph.
class _OnboardingPage {
  const _OnboardingPage({
    required this.asset,
    required this.title,
    required this.body,
  });

  final String asset;
  final String title;
  final String body;
}

const _pages = [
  _OnboardingPage(
    asset: 'assets/onboarding/exam_tree.svg',
    title: 'Every exam grows its own tree',
    body:
        'Add an exam and its topics. Each topic becomes a branch, and your '
        'finished study time grows leaves.',
  ),
  _OnboardingPage(
    asset: 'assets/onboarding/study_time.svg',
    title: 'Plan around the time you have',
    body:
        'Tell Tendra when you can study each week. Your plan fits inside '
        'those times and never goes past your exam date.',
  ),
  _OnboardingPage(
    asset: 'assets/onboarding/recovery.svg',
    title: 'Missed a session? Your plan can grow around it',
    body:
        'You review every change before it happens. Finished work always '
        'stays.',
  ),
];

/// The three onboarding pages (Figma AUTH-02a, b and c), shown after
/// "Create account" on Welcome and before Sign up.
///
/// The student can swipe, press "Next", or press "Skip" at any time. Nothing
/// is saved here: the pages only explain how Tendra works.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  var _page = 0;

  bool get _onLastPage => _page == _pages.length - 1;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// How long the slide between pages takes. Zero when the phone is set to
  /// reduce motion.
  Duration _slideDuration(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context)
      ? Duration.zero
      : const Duration(milliseconds: 250);

  void _goTo(int page) {
    final duration = _slideDuration(context);
    if (duration == Duration.zero) {
      _controller.jumpToPage(page);
    } else {
      _controller.animateToPage(
        page,
        duration: duration,
        curve: Curves.easeOut,
      );
    }
  }

  void _next() => _onLastPage ? _finish() : _goTo(_page + 1);

  /// Sign up takes this screen's place, so Back on Sign up returns to
  /// Welcome instead of the last onboarding page.
  void _finish() => context.pushReplacement(Routes.signUp);

  @override
  Widget build(BuildContext context) {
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
              TendraSpace.s16,
              TendraSpace.page,
              TendraSpace.s24,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _StepHeader(page: _page, pageCount: _pages.length),
                const SizedBox(height: TendraSpace.s16),
                Expanded(
                  child: PageView.builder(
                    controller: _controller,
                    itemCount: _pages.length,
                    onPageChanged: (page) => setState(() => _page = page),
                    itemBuilder: (context, index) =>
                        _OnboardingPageView(page: _pages[index]),
                  ),
                ),
                const SizedBox(height: TendraSpace.s16),
                TendraPrimaryButton(
                  label: _onLastPage ? 'Create account' : 'Next',
                  onPressed: _next,
                ),
                const SizedBox(height: TendraSpace.s8),
                Center(
                  child: TendraQuietButton(label: 'Skip', onPressed: _finish),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "Step 1 of 3" on the left and three dots on the right. The words carry
/// the meaning; the dots only repeat it.
class _StepHeader extends StatelessWidget {
  const _StepHeader({required this.page, required this.pageCount});

  final int page;
  final int pageCount;

  @override
  Widget build(BuildContext context) {
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 200);

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: TendraSize.minTouch),
      child: Row(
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
          ExcludeSemantics(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < pageCount; i++)
                  AnimatedContainer(
                    duration: duration,
                    margin: const EdgeInsets.only(left: TendraSpace.s8),
                    width: i == page ? 24 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: i == page
                          ? TendraColors.forest
                          : TendraColors.line,
                      borderRadius: BorderRadius.circular(TendraSpace.s4),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OnboardingPageView extends StatelessWidget {
  const _OnboardingPageView({required this.page});

  final _OnboardingPage page;

  @override
  Widget build(BuildContext context) {
    // Scrolls when the text is too tall (large system text, small phones).
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // The drawing is decoration: the title and paragraph say the same.
          ExcludeSemantics(
            child: AspectRatio(
              aspectRatio: 354 / 240,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: TendraColors.mintSoft,
                  borderRadius: BorderRadius.circular(TendraRadius.card),
                ),
                child: SvgPicture.asset(page.asset),
              ),
            ),
          ),
          const SizedBox(height: TendraSpace.s24),
          Semantics(
            header: true,
            child: Text(page.title, style: TendraText.section),
          ),
          const SizedBox(height: TendraSpace.s12),
          Text(page.body, style: TendraText.body),
        ],
      ),
    );
  }
}
