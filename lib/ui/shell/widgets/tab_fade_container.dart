import 'package:flutter/material.dart';

import 'package:tendra/ui/core/themes/tendra_motion.dart';

/// Holds the four tab screens. Like an IndexedStack, every tab keeps its
/// state and scroll position, but the tab you switch to fades in and rises
/// a few pixels (200 ms) instead of appearing at once.
///
/// Tabs you are not on are offstage, so they are not drawn, not tappable
/// and not read by screen readers. With "Remove animations" on, the switch
/// is instant.
class TabFadeContainer extends StatefulWidget {
  const TabFadeContainer({
    super.key,
    required this.currentIndex,
    required this.children,
  });

  final int currentIndex;
  final List<Widget> children;

  @override
  State<TabFadeContainer> createState() => _TabFadeContainerState();
}

class _TabFadeContainerState extends State<TabFadeContainer>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: TendraMotion.fade,
    value: 1,
  );
  late final _fade = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOut,
  );
  late final _rise = Tween<Offset>(
    begin: const Offset(0, 0.012),
    end: Offset.zero,
  ).animate(CurvedAnimation(parent: _controller, curve: TendraMotion.enter));

  static const _still = AlwaysStoppedAnimation<double>(1);
  static const _noRise = AlwaysStoppedAnimation<Offset>(Offset.zero);

  @override
  void didUpdateWidget(TabFadeContainer old) {
    super.didUpdateWidget(old);
    if (old.currentIndex != widget.currentIndex) {
      if (TendraMotion.reduced(context)) {
        _controller.value = 1;
      } else {
        _controller.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        for (var i = 0; i < widget.children.length; i++)
          // The same wrappers for every tab, always, so switching tabs never
          // rebuilds a tab from scratch (which would lose its state).
          Offstage(
            offstage: i != widget.currentIndex,
            child: TickerMode(
              enabled: i == widget.currentIndex,
              child: FadeTransition(
                opacity: i == widget.currentIndex ? _fade : _still,
                child: SlideTransition(
                  position: i == widget.currentIndex ? _rise : _noRise,
                  child: widget.children[i],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
